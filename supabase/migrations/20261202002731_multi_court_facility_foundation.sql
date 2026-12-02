-- Additive foundation only. Existing stadium identifiers and booking records are unchanged.
-- No automatic grouping of historical stadiums; backfill and activation are separate steps.
create table public.facilities (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.users(id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 200),
  description text,
  governorate text not null check (length(btrim(governorate)) > 0),
  city text,
  address text,
  lat numeric check (lat between -90 and 90),
  lng numeric check (lng between -180 and 180),
  images text[] not null default '{}',
  features jsonb not null default '{}'::jsonb,
  status text not null default 'pending' check (status in ('pending','approved','suspended','rejected')),
  maintenance_until timestamptz,
  maintenance_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint facilities_one_per_owner unique (owner_id),
  constraint facilities_id_owner_unique unique (id, owner_id),
  constraint facilities_coordinate_pair check ((lat is null) = (lng is null))
);
alter table public.facilities enable row level security;
-- Fail closed until publication/owner/admin APIs and their policies are implemented.
revoke all on table public.facilities from public, anon, authenticated;
alter table public.stadiums add column facility_id uuid;
alter table public.stadiums add constraint stadiums_facility_owner_required
  check (facility_id is null or owner_id is not null);
alter table public.stadiums add constraint stadiums_facility_owner_fkey
  foreign key (facility_id, owner_id) references public.facilities(id, owner_id);
create index stadiums_facility_owner_idx on public.stadiums (facility_id, owner_id);
-- A column-level revoke cannot override existing table-wide privileges. At this phase,
-- the composite foreign key protects owner consistency; no facility is created or published.
comment on table public.facilities is 'Multi-court foundation; no client access until the controlled activation migration.';
comment on column public.stadiums.facility_id is 'Nullable during compatibility phase; existing booking resource stays stadium_id.';
