-- Facility drafts: owner may manage own pending draft; admin can inspect all.
-- Publication, status changes, and linking courts are separate privileged operations.
grant select on public.facilities to authenticated;
grant insert (owner_id,name,description,governorate,city,address,lat,lng,images,features) on public.facilities to authenticated;
grant update (name,description,governorate,city,address,lat,lng,images,features) on public.facilities to authenticated;
create policy facilities_read_owner_or_admin on public.facilities for select to authenticated
using (
  (select public.vsp_is_admin_actor())
  or (owner_id=(select auth.uid()) and exists (select 1 from public.users u where u.id=(select auth.uid()) and u.role='owner' and coalesce(u.is_blocked,false)=false))
);
create policy facilities_insert_owner_draft on public.facilities for insert to authenticated
with check (
  owner_id=(select auth.uid()) and status='pending'
  and exists (select 1 from public.users u where u.id=(select auth.uid()) and u.role='owner' and coalesce(u.is_blocked,false)=false)
);
create policy facilities_update_owner_draft on public.facilities for update to authenticated
using (
  owner_id=(select auth.uid()) and status='pending'
  and exists (select 1 from public.users u where u.id=(select auth.uid()) and u.role='owner' and coalesce(u.is_blocked,false)=false)
)
with check (
  owner_id=(select auth.uid()) and status='pending'
  and exists (select 1 from public.users u where u.id=(select auth.uid()) and u.role='owner' and coalesce(u.is_blocked,false)=false)
);
create schema if not exists vsp_facilities_private;
revoke all on schema vsp_facilities_private from public, anon, authenticated;
create function vsp_facilities_private.touch_facility_updated_at() returns trigger
language plpgsql set search_path='' as $fn$
begin
  new.updated_at := now();
  return new;
end;
$fn$;
revoke all on function vsp_facilities_private.touch_facility_updated_at() from public, anon, authenticated;
create trigger facilities_touch_updated_at before update on public.facilities
for each row execute function vsp_facilities_private.touch_facility_updated_at();
comment on table public.facilities is 'Owner draft and admin inspection enabled; no public reads, client approval, deletion or court linking activation.';
