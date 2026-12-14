-- Cosmetic rewards for new, mutually agreed team challenge results only.
-- This is a separate account ledger; it does not write standings or payments.
create table public.player_avatar_match_rewards (
  booking_id uuid not null references public.bookings(id) on delete cascade,
  user_id uuid not null,
  awarded_at timestamptz not null default now(),
  primary key (user_id, booking_id)
);
alter table public.player_avatar_match_rewards enable row level security;
revoke all on table public.player_avatar_match_rewards from public, anon, authenticated;
grant select on table public.player_avatar_match_rewards to authenticated;
create policy "Read own cosmetic match receipts" on public.player_avatar_match_rewards
  for select to authenticated using (user_id = (select auth.uid()));

-- Hook only the existing second-captain agreement branch. If a target
-- has a different result implementation, abort rather than guessing.
do $migration$
declare
  body text := pg_get_functiondef('public.submit_challenge_result_atomic(uuid,uuid,text)'::regprocedure);
  anchor text := $anchor$    RETURNING gamification_summary INTO v_updated_summary;

    RETURN jsonb_build_object($anchor$;
  addition text := $addition$    RETURNING gamification_summary INTO v_updated_summary;

    INSERT INTO public.player_avatar_match_rewards(booking_id, user_id)
    SELECT DISTINCT p_booking_id, m.user_id
    FROM public.team_members m
    WHERE m.team_id IN (v_booking.player_team_id, v_booking.opponent_team_id)
      AND m.user_id IS NOT NULL
      AND m.joined_at <= v_booking.end_time
    ON CONFLICT (user_id, booking_id) DO NOTHING;

    RETURN jsonb_build_object($addition$;
begin
  if length(body) - length(replace(body, anchor, '')) <> length(anchor)
      or position('IF v_existing_outcome = p_outcome THEN' in body) = 0 then
    raise exception 'Review the challenge agreement RPC before applying avatar rewards';
  end if;
  execute replace(body, anchor, addition);
end;
$migration$;

-- Keep cosmetics earned on the server; old equipped values can be retained.
create function public.enforce_avatar_match_wardrobe()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  old_config jsonb;
  required_count integer := 0;
begin
  if TG_OP = 'UPDATE' then
    old_config := OLD.configuration;
  else
    select configuration into old_config from public.player_avatar_configs
      where user_id = NEW.user_id;
  end if;
  if NEW.configuration->>'boots' = '2'
      and (old_config->>'boots') is distinct from '2' then
    required_count := 1;
  end if;
  if NEW.configuration->>'accessory' in ('1','2')
     and (old_config->>'accessory') is distinct from (NEW.configuration->>'accessory') then
    required_count := 2;
  end if;
  if required_count > 0 and (select count(*) from (
      select 1 from public.player_avatar_match_rewards
      where user_id = NEW.user_id limit required_count
    ) granted) < required_count then
    raise exception 'Avatar option has not been unlocked' using errcode = '23514';
  end if;
  return NEW;
end;
$$;
revoke all on function public.enforce_avatar_match_wardrobe() from public, anon, authenticated;
create trigger avatar_match_wardrobe_guard before insert or update
  on public.player_avatar_configs for each row
  execute function public.enforce_avatar_match_wardrobe();
