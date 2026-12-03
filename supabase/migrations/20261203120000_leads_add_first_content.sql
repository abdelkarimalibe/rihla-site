-- The utm_content value of the first campaign that brought the visitor.
-- For a Rihla Recap link (rihla.fyi/r/<slug>) it is the slug of the restaurant that
-- shared it, so each lead is credited to the restaurant whose Recap brought it.
-- Applied to the live project (jklawobuebcqpteekclz) on 2026-12-03.
alter table public.leads add column first_content text;

alter table public.leads
  add constraint leads_first_content_not_oversized
  check (coalesce(char_length(first_content), 0) <= 200);

comment on column public.leads.first_content is
  'utm_content of the first campaign. For a Recap link: the slug of the restaurant that shared it.';
