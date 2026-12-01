-- A tiny function the GitHub keep-awake job calls every two days, so the
-- free-plan project is never paused for inactivity. It reads no table and
-- returns 1. Only anon may call it.
-- Applied to the live project on 2026-12-01.
create or replace function public.keepalive()
returns integer
language sql
stable
security invoker
set search_path = ''
as $$ select 1 $$;

revoke all on function public.keepalive() from public;
grant execute on function public.keepalive() to anon;
