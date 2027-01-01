// welcome-email: sends one welcome email to someone who just joined a Rihla
// email list (leads.kind = 'diner_list').
//
// How it is called: a database trigger on public.leads (see the migration
// *_welcome_email.sql) decides whether a new row should get a welcome, marks it
// welcome_status = 'queued', and posts {"id": "<lead id>"} here.
//
// Safe to call by anyone: it only sends for a row that is still 'queued', and
// claims the row first, so each lead gets at most one email. The trigger has
// already applied the rules (one welcome per address, at most 40 a day).
//
// Sends through Google Workspace (smtp.gmail.com, port 465; Edge Functions
// cannot use 25 or 587) from hello@rihla.fyi.
// Secrets (Supabase, Edge Functions, Secrets): SMTP_USER and SMTP_PASS, the
// same Google account and an app password for it. Optional: WELCOME_FROM.

import nodemailer from "npm:nodemailer@6.9.16";
import { buildWelcome } from "./email.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const SMTP_USER = Deno.env.get("SMTP_USER");
const SMTP_PASS = Deno.env.get("SMTP_PASS");
const FROM = Deno.env.get("WELCOME_FROM") ?? '"Rihla" <hello@rihla.fyi>';

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

const db = (path: string, init: RequestInit = {}) =>
  fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    ...init,
    headers: {
      apikey: SERVICE_KEY,
      Authorization: `Bearer ${SERVICE_KEY}`,
      "Content-Type": "application/json",
      ...(init.headers ?? {}),
    },
  });

const transport = () =>
  nodemailer.createTransport({
    host: "smtp.gmail.com",
    port: 465,
    secure: true,
    auth: SMTP_USER && SMTP_PASS ? { user: SMTP_USER, pass: SMTP_PASS } : undefined,
    connectionTimeout: 15000,
  });

async function setStatus(id: string, status: string) {
  await db(`leads?id=eq.${id}`, {
    method: "PATCH",
    headers: { Prefer: "return=minimal" },
    body: JSON.stringify({ welcome_status: status, welcome_at: status === "sent" ? new Date().toISOString() : null }),
  });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ ok: false }, 405);
  let payload: { id?: unknown; probe?: unknown };
  try {
    payload = await req.json();
  } catch {
    return json({ ok: false, reason: "bad_json" }, 400);
  }

  // Connection check only: can this function reach Gmail's mail server?
  // Sends nothing.
  if (payload.probe === true) {
    try {
      const t = nodemailer.createTransport({ host: "smtp.gmail.com", port: 465, secure: true, connectionTimeout: 15000 });
      await t.verify();
      return json({ ok: true, probe: "connected" });
    } catch (e) {
      const m = String((e as Error)?.message ?? e);
      // Without a login, Gmail answering at all (even "auth required") means the connection works.
      return json({ ok: /auth|credentials|AUTH/i.test(m), probe: m.slice(0, 200) });
    }
  }

  const id = payload.id;
  if (typeof id !== "string" || !/^[0-9a-f-]{36}$/i.test(id)) return json({ ok: false, reason: "bad_id" }, 400);

  if (!SMTP_USER || !SMTP_PASS) {
    console.log(`welcome-email: SMTP_USER / SMTP_PASS not set yet, ${id} stays queued`);
    return json({ ok: false, reason: "smtp_not_configured" }, 503);
  }

  // Claim the row: only one caller can move it from queued to sending.
  const claim = await db(`leads?id=eq.${id}&welcome_status=eq.queued&select=id,email,area,kind`, {
    method: "PATCH",
    headers: { Prefer: "return=representation" },
    body: JSON.stringify({ welcome_status: "sending" }),
  });
  if (!claim.ok) {
    console.error(`welcome-email: claim failed ${claim.status} ${await claim.text()}`);
    return json({ ok: false, reason: "db" }, 500);
  }
  const rows = await claim.json();
  if (!rows.length) return json({ ok: true, skipped: "not_queued" });
  const lead = rows[0];
  if (lead.kind !== "diner_list" || !lead.email) {
    await setStatus(id, "skipped_not_list");
    return json({ ok: true, skipped: "not_list" });
  }

  const msg = buildWelcome(lead);
  try {
    await transport().sendMail({
      from: FROM,
      to: lead.email,
      replyTo: "hello@rihla.fyi",
      subject: msg.subject,
      text: msg.text,
      html: msg.html,
      headers: { "List-Unsubscribe": "<mailto:hello@rihla.fyi?subject=unsubscribe>" },
    });
    await setStatus(id, "sent");
    console.log(`welcome-email: sent ${id}`);
    return json({ ok: true, sent: true });
  } catch (e) {
    const m = String((e as Error)?.message ?? e).slice(0, 180);
    console.error(`welcome-email: send failed ${id}: ${m}`);
    await setStatus(id, `failed: ${m}`);
    return json({ ok: false, reason: "send_failed" }, 502);
  }
});
