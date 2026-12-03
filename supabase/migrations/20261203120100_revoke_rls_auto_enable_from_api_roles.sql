-- rls_auto_enable() is the event trigger function behind "ensure_rls": it switches on
-- row level security for every new table in public. It only ever runs as an event
-- trigger, so website visitors and signed-in users have no reason to call it.
-- Firing an event trigger does not check EXECUTE, so it keeps working (checked on
-- 2026-12-03: a new table still got RLS, and the anon role was refused).
-- Applied to the live project (jklawobuebcqpteekclz) on 2026-12-03.
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
