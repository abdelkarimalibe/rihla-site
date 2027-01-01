-- Welcome email for new list sign-ups (leads.kind = 'diner_list').
-- A BEFORE trigger decides whether the row gets a welcome and marks it;
-- an AFTER trigger hands queued rows to the welcome-email Edge Function.
--
-- welcome_status values:
--   queued / sending / sent            the normal path
--   failed: <reason>                   the send failed (see function logs)
--   skipped_already_welcomed           this address already got one
--   skipped_daily_cap                  40 welcomes in the last 24 hours (spam guard)
--   before_launch                      signed up before welcomes existed
--   null                               not a list sign-up

create extension if not exists pg_net;

alter table public.leads add column if not exists welcome_status text;
alter table public.leads add column if not exists welcome_at timestamptz;

update public.leads set welcome_status = 'before_launch'
where kind = 'diner_list' and welcome_status is null;

create or replace function public.leads_welcome_gate()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Never trust these from the website.
  new.welcome_status := null;
  new.welcome_at := null;

  if new.kind <> 'diner_list' or new.email is null
     or new.email !~* '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' then
    return new;
  end if;

  if exists (
    select 1 from public.leads
    where lower(email) = lower(new.email)
      and welcome_status in ('queued', 'sending', 'sent')
  ) then
    new.welcome_status := 'skipped_already_welcomed';
  elsif (
    select count(*) from public.leads
    where welcome_status in ('queued', 'sending', 'sent')
      and created_at > now() - interval '24 hours'
  ) >= 40 then
    new.welcome_status := 'skipped_daily_cap';
  else
    new.welcome_status := 'queued';
  end if;
  return new;
end;
$$;

create or replace function public.leads_welcome_send()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform net.http_post(
    url := 'https://jklawobuebcqpteekclz.supabase.co/functions/v1/welcome-email',
    body := jsonb_build_object('id', new.id),
    headers := '{"Content-Type": "application/json"}'::jsonb
  );
  return null;
end;
$$;

revoke all on function public.leads_welcome_gate() from public, anon, authenticated;
revoke all on function public.leads_welcome_send() from public, anon, authenticated;

drop trigger if exists leads_welcome_gate on public.leads;
create trigger leads_welcome_gate
  before insert on public.leads
  for each row execute function public.leads_welcome_gate();

drop trigger if exists leads_welcome_send on public.leads;
create trigger leads_welcome_send
  after insert on public.leads
  for each row when (new.welcome_status = 'queued')
  execute function public.leads_welcome_send();
