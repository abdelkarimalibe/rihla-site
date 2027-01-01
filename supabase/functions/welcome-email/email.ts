// Welcome email for people who join a Rihla email list.
// Same navy and gold frame as the account emails in /emails/auth.
// Only fixed copy goes in: the one thing from the sign-up that appears is the
// address itself (escaped), and the version is picked from a fixed list.

const ENTITIES: Record<string, string> = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" };
const esc = (s: unknown) => String(s).replace(/[&<>"']/g, (c: string) => ENTITIES[c]);

const VERSIONS = {
  Astoria: {
    subject: "You're on the Astoria list",
    preheader: "New halal spots in Astoria come straight to this inbox.",
    heading: "You're on the Astoria list",
    body: [
      "Thanks for joining. When we add a new halal spot in Astoria, you'll hear about it here first.",
      "Every place on the page is labeled with how we know it's halal, and when we last checked.",
    ],
    cta: "See the Astoria spots",
    url: "https://rihla.fyi/astoria.html?utm_source=rihla&utm_medium=email&utm_campaign=welcome_astoria",
  },
  NYC: {
    subject: "You're on the Rihla list",
    preheader: "The free NYC halal list comes to this inbox when it's ready.",
    heading: "You're on the list",
    body: [
      "Thanks for joining. We're checking the best halal spots in New York one by one, and the free NYC list comes to this inbox when it's ready.",
      "Astoria is up first. Every place there is labeled with how we know it's halal, and when we last checked.",
    ],
    cta: "See the Astoria spots",
    url: "https://rihla.fyi/astoria.html?utm_source=rihla&utm_medium=email&utm_campaign=welcome_nyc",
  },
};

export function buildWelcome(lead: { email: string; area?: string | null }) {
  const v = lead.area === "Astoria" ? VERSIONS.Astoria : VERSIONS.NYC;
  const to = esc(lead.email);
  const html = `<!doctype html>
<html>
<head>
<meta charset="utf-8">
<title>${esc(v.subject)}</title>
</head>
<body style="margin:0;padding:0;background-color:#080D1A;font-family:Arial,Helvetica,sans-serif;">
<div style="display:none;max-height:0px;overflow:hidden;mso-hide:all;" aria-hidden="true">${esc(v.preheader)}&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background-color:#080D1A;">
<tr><td align="center" style="padding:48px 16px;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;">
<tr><td style="text-align:center;padding:0 0 32px;">
<span style="font-size:44px;color:#C8943C;">ر</span>
<div style="font-size:20px;color:#ffffff;letter-spacing:2px;margin-top:8px;">RIHLA</div>
</td></tr>
<tr><td style="text-align:center;">
<h1 style="color:#ffffff;font-size:24px;margin:0 0 16px;">${esc(v.heading)}</h1>
${v.body.map((p: string) => `<p style="color:#9AA3B2;font-size:16px;line-height:1.6;margin:0 0 16px;">${esc(p)}</p>`).join("\n")}
<p style="margin:16px 0 32px;">
<a href="${v.url}" style="display:inline-block;background-color:transparent;color:#C8943C;font-size:16px;font-weight:bold;padding:14px 36px;border:2px solid #C8943C;border-radius:6px;text-decoration:none;">${esc(v.cta)}</a>
</p>
</td></tr>
<tr><td style="border-top:1px solid #222222;padding:24px 0 0;">
<p style="color:#777777;font-size:13px;line-height:1.6;text-align:center;margin:0;">This email was sent to ${to} because you joined a Rihla list at rihla.fyi. Not you, or don't want these emails? Reply "stop" and we'll take you off the list.</p>
<p style="color:#777777;font-size:13px;text-align:center;margin:12px 0 0;">Rihla. Verified halal.</p>
</td></tr>
</table>
</td></tr>
</table>
</body>
</html>`;
  const text = [
    "RIHLA",
    "",
    v.heading,
    "",
    ...v.body.flatMap((p: string) => [p, ""]),
    `${v.cta}: ${v.url}`,
    "",
    "--",
    `This email was sent to ${lead.email} because you joined a Rihla list at rihla.fyi. Not you, or don't want these emails? Reply "stop" and we'll take you off the list.`,
    "Rihla. Verified halal.",
  ].join("\n");
  return { subject: v.subject, html, text };
}
