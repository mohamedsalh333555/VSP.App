begin;

create table public.team_avatar_kits (
  team_id uuid primary key references public.teams(id) on delete cascade,
  kit_index smallint not null check (kit_index between 0 and 2),
  updated_at timestamptz not null default now()
);
alter table public.team_avatar_kits enable row level security;
revoke all on table public.team_avatar_kits from public, anon, authenticated, service_role;

-- Outfit only: no avatar rows, roster details, or private profile values are exposed.
create function public.get_team_avatar_kit(p_team_id uuid)
returns smallint
language sql stable security definer
set search_path = ''
as $$
  select case
    when auth.uid() is not null and
      coalesce(auth.jwt() ->> 'is_anonymous', 'false') = 'false' and
      exists (
        select 1 from public.teams t where t.id = p_team_id and
          (t.captain_id = auth.uid() or exists (
            select 1 from public.team_members tm
            where tm.team_id = t.id and tm.user_id = auth.uid()
          ))
      )
    then coalesce((
      select k.kit_index from public.team_avatar_kits k where k.team_id = p_team_id
    ), 0::smallint)
    else null
  end
$$;

create function public.set_team_avatar_kit(p_team_id uuid, p_kit_index integer)
returns smallint
language plpgsql security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_captain uuid;
begin
  if v_user is null or coalesce(auth.jwt() ->> 'is_anonymous', 'false') <> 'false' then
    raise exception using errcode = '42501', message = 'Team captain required';
  end if;
  if p_kit_index is null or p_kit_index not between 0 and 2 then
    raise exception using errcode = '22023', message = 'Unknown team kit';
  end if;

  select t.captain_id into v_captain from public.teams t
    where t.id = p_team_id for update;
  if v_captain is distinct from v_user then
    raise exception using errcode = '42501', message = 'Team captain required';
  end if;

  insert into public.team_avatar_kits (team_id, kit_index)
    values (p_team_id, p_kit_index)
    on conflict (team_id) do update set
      kit_index = excluded.kit_index, updated_at = now();
  return p_kit_index;
end;
$$;

revoke execute on function public.get_team_avatar_kit(uuid) from public, anon, authenticated, service_role;
revoke execute on function public.set_team_avatar_kit(uuid, integer) from public, anon, authenticated, service_role;
grant execute on function public.get_team_avatar_kit(uuid) to authenticated;
grant execute on function public.set_team_avatar_kit(uuid, integer) to authenticated;

commit;
