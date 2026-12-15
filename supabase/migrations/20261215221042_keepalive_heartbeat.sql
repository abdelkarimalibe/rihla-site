-- The old keepalive() only ran "select 1", which touches no table. Supabase
-- still paused the project (Dec 2026), because the free plan looks for real
-- database activity. keepalive() now writes one row in a heartbeat table.

create table if not exists public.heartbeat (
  id smallint primary key default 1 check (id = 1),
  beat_at timestamptz not null default now(),
  beats bigint not null default 0
);

-- RLS on with no policies: the API roles can't read or write it directly.
alter table public.heartbeat enable row level security;
revoke all on table public.heartbeat from anon, authenticated;

insert into public.heartbeat (id) values (1) on conflict (id) do nothing;

-- Security definer so anon can bump the one row without table rights.
-- It only updates the heartbeat row and returns the new count.
create or replace function public.keepalive()
returns integer
language sql
volatile
security definer
set search_path = ''
as $$
  update public.heartbeat
     set beat_at = now(), beats = beats + 1
   where id = 1
  returning beats::integer;
$$;

revoke all on function public.keepalive() from public;
grant execute on function public.keepalive() to anon;
