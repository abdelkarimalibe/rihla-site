-- Queries for the scans table. Run them in the Supabase dashboard, SQL Editor.
-- Times are shown in New York time. Replace 'mokafe' with the restaurant's slug.

-- 1. Scans per restaurant, per month (card and email separately)
select spot,
       to_char(date_trunc('month', scanned_at at time zone 'America/New_York'), 'YYYY-MM') as month,
       count(*) filter (where source = 'qr')    as card_scans,
       count(*) filter (where source = 'email') as email_clicks
from public.scans
group by spot, 2
order by spot, 2;

-- 2. One restaurant's Recap numbers for a year (fills the RECAP object in recap-demo.html)
with s as (
  select scanned_at at time zone 'America/New_York' as t
  from public.scans
  where spot = 'mokafe' and source = 'qr'
    and scanned_at >= '2026-01-01' and scanned_at < '2027-01-01'
)
select
  (select count(*) from s)                                      as total_scans,
  (select min(t)::date from s)                                  as first_scan,
  (select to_char(t, 'FMDay') from s group by 1 order by count(*) desc limit 1) as busiest_day,
  (select round(100.0 * max(c) / nullif(sum(c), 0)) from
     (select count(*) c from s group by extract(isodow from t)) d)              as busiest_day_pct,
  (select extract(hour from t)::int from s group by 1 order by count(*) desc limit 1) as busiest_hour_starts;

-- 3. The same restaurant, scans per week (Monday to Sunday): the "weeks" list in RECAP
select date_trunc('week', scanned_at at time zone 'America/New_York')::date as week_of,
       count(*) as scans
from public.scans
where spot = 'mokafe' and source = 'qr'
group by 1
order by 1;

-- 4. Rank among restaurants for the year (topPercent in RECAP).
-- Only meaningful, and only to be shown, once 10 or more restaurants are on Rihla.
select spot, count(*) as scans,
       ceil(100.0 * rank() over (order by count(*) desc) / count(*) over ()) as top_percent
from public.scans
where source = 'qr' and scanned_at >= '2026-01-01' and scanned_at < '2027-01-01'
group by spot
order by scans desc;
