-- Counting QR scans in Rihla's own database, so the monthly report and the year-end
-- Recap do not depend on whether a diner accepted analytics cookies.
-- One row per scan: which restaurant, when, and whether it came from the counter card
-- or a Rihla email. Nothing about the visitor is stored.
-- Applied to the live project (jklawobuebcqpteekclz) on 2026-12-03.

-- Restaurants whose Rihla QR card is placed. Scans are only accepted for these.
create table public.spots (
  slug       text primary key,
  name       text not null,
  placed_on  date,
  active     boolean not null default true,
  created_at timestamptz not null default now(),
  constraint spots_slug_format check (slug ~ '^[a-z0-9-]{1,60}$'),
  constraint spots_name_length check (char_length(name) between 1 and 200)
);
comment on table public.spots is
  'Restaurants whose Rihla QR card is placed. Add a row when a card goes on a counter; set active to false when it comes off. Only scans for active rows are saved. Not readable by the website.';

alter table public.spots enable row level security;
revoke all on table public.spots from anon, authenticated;

create table public.scans (
  id         uuid primary key default gen_random_uuid(),
  scanned_at timestamptz not null default now(),
  spot       text not null references public.spots (slug) on update cascade,
  -- qr: a scan of the counter card. email: a click on a Rihla email link with ?spot=.
  source     text not null default 'qr',
  constraint scans_source_known check (source in ('qr', 'email'))
);
comment on table public.scans is
  'One row per QR scan or email click to a restaurant. Insert-only for the website, which can set spot and source only; the time comes from the database.';

create index scans_spot_time_idx on public.scans (spot, scanned_at desc);

alter table public.scans enable row level security;
revoke all on table public.scans from anon, authenticated;
-- Column-level: the website may only fill in spot and source. scanned_at and id
-- always come from the database, so a scan cannot be backdated.
grant insert (spot, source) on table public.scans to anon, authenticated;

create policy "Website can record a scan"
  on public.scans
  for insert
  to anon, authenticated
  with check (true);

-- Refuse scans for restaurants whose card is not active, and more than 30 scans a
-- minute for one restaurant (a real counter never sees that; a script would).
-- SECURITY DEFINER so it can read spots and scans, which the website cannot.
create or replace function public.scans_check()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.spots s where s.slug = new.spot and s.active) then
    raise exception 'No active Rihla card for %', new.spot using errcode = 'P0001';
  end if;
  if (select count(*) from public.scans c
        where c.spot = new.spot and c.scanned_at > now() - interval '1 minute') >= 30 then
    raise exception 'Too many scans for % in the last minute', new.spot using errcode = 'P0001';
  end if;
  return new;
end
$$;
revoke execute on function public.scans_check() from public, anon, authenticated;

create trigger scans_check
  before insert on public.scans
  for each row execute function public.scans_check();

-- The one card the site lists as placed (PLACED_SPOTS in index.html on 2026-12-03).
insert into public.spots (slug, name) values ('mokafe', 'MOKAFE');
