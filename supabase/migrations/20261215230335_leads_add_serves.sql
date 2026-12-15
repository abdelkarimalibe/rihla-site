-- Owners now say what they serve when they claim a spot. Places with no
-- meat on the menu (cafés, bakeries, sweets) get an ingredient check instead
-- of a meat certificate, so Rihla needs to know which check to prepare.
alter table public.leads
  add column if not exists serves text;

alter table public.leads
  drop constraint if exists leads_serves_known;
alter table public.leads
  add constraint leads_serves_known check (serves is null or serves in ('meat', 'no_meat'));
