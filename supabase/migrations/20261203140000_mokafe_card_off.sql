-- MOKAFE's card is no longer on the counter (owner, 2026-12-03). Scans for it are refused
-- from now on; the row stays so the history and the slug are kept.
-- Applied to the live project (jklawobuebcqpteekclz) on 2026-12-03.
update public.spots set active = false where slug = 'mokafe';
