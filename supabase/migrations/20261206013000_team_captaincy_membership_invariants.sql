-- One captaincy and up to two memberships at other teams, without changing rosters.
BEGIN;
SET LOCAL lock_timeout = '5s';
LOCK TABLE public.teams, public.team_members IN SHARE ROW EXCLUSIVE MODE;

-- Fail the entire rollout if data changed since the audit. Never delete or reassign.
DO $preflight$
BEGIN
  IF EXISTS (SELECT 1 FROM public.teams GROUP BY captain_id HAVING count(*) > 1)
     OR EXISTS (
       SELECT 1 FROM public.teams t WHERE NOT EXISTS (
         SELECT 1 FROM public.team_members m WHERE m.team_id=t.id AND m.user_id=t.captain_id
       )
     )
     OR EXISTS (
       SELECT 1 FROM public.team_members m JOIN public.teams t ON t.id=m.team_id
       GROUP BY m.user_id
       HAVING count(*) > 3 OR count(*) FILTER (WHERE t.captain_id IS DISTINCT FROM m.user_id) > 2
     ) THEN
    RAISE EXCEPTION 'TEAM_POLICY_EXISTING_CONFLICT: Review inconsistent records before applying; no data changed.';
  END IF;
END;
$preflight$;

CREATE UNIQUE INDEX teams_one_per_captain_uidx ON public.teams(captain_id);

-- Creation puts the team and its captain roster/member in the same transaction.
-- Defer the circular FK until that transaction commits; cascades still remove
-- a deleted team and its members. Direct removal of its current captain fails.
ALTER TABLE public.teams
  ADD CONSTRAINT team_captain_must_be_member
  FOREIGN KEY (id,captain_id) REFERENCES public.team_members(team_id,user_id)
  DEFERRABLE INITIALLY DEFERRED;

CREATE FUNCTION public.vsp_lock_team_policy_players(p_ids uuid[])
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE v_id uuid;
BEGIN
  -- Counts after an advisory wait require a fresh snapshot; production RPCs
  -- use READ COMMITTED. Do not permit a stale repeatable-read count to commit.
  IF current_setting('transaction_isolation') NOT IN ('read committed','read uncommitted') THEN
    RAISE EXCEPTION SQLSTATE '25000' USING MESSAGE = 'TEAM_POLICY_REQUIRES_READ_COMMITTED';
  END IF;
  FOR v_id IN SELECT DISTINCT x FROM unnest(p_ids) x WHERE x IS NOT NULL ORDER BY x LOOP
    PERFORM pg_advisory_xact_lock(hashtextextended('player_teams:' || v_id::text, 0));
  END LOOP;
END;
$fn$;

CREATE FUNCTION public.vsp_check_team_captain_limit()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE v_old_captain uuid;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.captain_id IS NOT DISTINCT FROM OLD.captain_id THEN RETURN NEW; END IF;
    v_old_captain := OLD.captain_id;
  END IF;

  PERFORM public.vsp_lock_team_policy_players(ARRAY[v_old_captain,NEW.captain_id]);
  IF EXISTS (SELECT 1 FROM public.teams WHERE captain_id=NEW.captain_id AND id<>NEW.id) THEN
    RAISE EXCEPTION 'TEAM_CAPTAIN_LIMIT_REACHED';
  END IF;

  -- A handover doesn't remove the former captain from the roster. Reject
  -- if converting that membership to a joined team would put them above two.
  IF v_old_captain IS NOT NULL AND (
    SELECT count(*) FROM public.team_members WHERE user_id=v_old_captain
  ) > 2 THEN
    RAISE EXCEPTION 'TEAM_TRANSFER_PREVIOUS_CAPTAIN_JOIN_LIMIT';
  END IF;
  RETURN NEW;
END;
$fn$;
CREATE TRIGGER trg_vsp_team_captain_limit
  BEFORE INSERT OR UPDATE OF captain_id ON public.teams
  FOR EACH ROW EXECUTE FUNCTION public.vsp_check_team_captain_limit();

CREATE OR REPLACE FUNCTION public.check_team_and_member_limits()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_old_team uuid;
  v_old_player uuid;
  v_team uuid;
  v_target_captain uuid;
  v_other_count integer;
  v_other_joined integer;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF (NEW.team_id, NEW.user_id) IS NOT DISTINCT FROM (OLD.team_id, OLD.user_id)
      THEN RETURN NEW; END IF;
    v_old_team:=OLD.team_id;
    v_old_player:=OLD.user_id;
  END IF;

  -- Match RPC lock order: team row first, then existing team and player
  -- advisory keys. A new team prelocks the roster before it is visible.
  FOR v_team IN SELECT DISTINCT x FROM unnest(ARRAY[v_old_team,NEW.team_id]) x WHERE x IS NOT NULL ORDER BY x LOOP
    PERFORM 1 FROM public.teams WHERE id=v_team FOR KEY SHARE;
    PERFORM pg_advisory_xact_lock(hashtextextended('team_cap:' || v_team::text, 0));
  END LOOP;
  PERFORM public.vsp_lock_team_policy_players(ARRAY[v_old_player,NEW.user_id]);

  IF (SELECT count(*) FROM public.team_members m
      WHERE m.team_id=NEW.team_id AND m.user_id<>NEW.user_id
        AND (m.team_id,m.user_id) IS DISTINCT FROM (v_old_team,v_old_player)) >= 8 THEN
    RAISE EXCEPTION 'TEAM_CAPACITY_REACHED';
  END IF;

  SELECT captain_id INTO v_target_captain FROM public.teams WHERE id=NEW.team_id;
  SELECT count(*),count(*) FILTER (WHERE t.captain_id IS DISTINCT FROM NEW.user_id)
    INTO v_other_count,v_other_joined
    FROM public.team_members m JOIN public.teams t ON t.id=m.team_id
    WHERE m.user_id=NEW.user_id AND m.team_id<>NEW.team_id
      AND (m.team_id,m.user_id) IS DISTINCT FROM (v_old_team,v_old_player);
  IF v_other_count>=3 THEN RAISE EXCEPTION 'TEAM_PLAYER_TOTAL_LIMIT_REACHED'; END IF;
  IF v_target_captain IS DISTINCT FROM NEW.user_id AND v_other_joined>=2
    THEN RAISE EXCEPTION 'TEAM_JOIN_LIMIT_REACHED'; END IF;
  RETURN NEW;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_check_team_and_member_limits ON public.team_members;
CREATE TRIGGER trg_check_team_and_member_limits
  BEFORE INSERT OR UPDATE OF team_id,user_id ON public.team_members
  FOR EACH ROW EXECUTE FUNCTION public.check_team_and_member_limits();

-- These aren't public API endpoints (the existing team RPC grants are unchanged).
REVOKE ALL ON FUNCTION public.vsp_lock_team_policy_players(uuid[]) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.vsp_check_team_captain_limit() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.create_team_atomic(p_data jsonb, p_member_uids uuid[] DEFAULT ARRAY[]::uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_team_id uuid;
  v_caller uuid := auth.uid();
  v_count int;
  v_name text;
  v_captain_governorate text;
BEGIN
  IF v_caller IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  PERFORM set_config('vsp.system_override', 'true', true);

  v_count := coalesce(array_length(p_member_uids, 1), 0);
  v_name := trim(coalesce(p_data->>'name', ''));

  IF v_count < 1 OR v_count > 8 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Team members must be between 1 and 8');
  END IF;

  IF cardinality(ARRAY(SELECT DISTINCT x FROM unnest(p_member_uids) x)) <> v_count THEN
    RETURN jsonb_build_object('success', false, 'error', 'Duplicate team member');
  END IF;

  IF p_member_uids[1] IS DISTINCT FROM v_caller THEN
    RETURN jsonb_build_object('success', false, 'error', 'Only the captain can create the team');
  END IF;

  IF v_name = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Team name is required');
  END IF;

  SELECT governorate
    INTO v_captain_governorate
  FROM public.users
  WHERE id = v_caller;

  IF v_captain_governorate IS NULL OR btrim(v_captain_governorate) = '' THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'CAPTAIN_GOVERNORATE_REQUIRED',
      'message', 'يجب تحديد محافظة الكابتن قبل إنشاء الفريق.'
    );
  END IF;

  IF (SELECT count(*) FROM public.users WHERE id = ANY(p_member_uids)) <> v_count THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'INVALID_TEAM_MEMBER',
      'message', 'أحد اللاعبين غير موجود في النظام.'
    );
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.users u
    WHERE u.id = ANY(p_member_uids)
      AND (
        u.governorate IS NULL
        OR btrim(u.governorate) = ''
        OR lower(btrim(u.governorate)) <> lower(btrim(v_captain_governorate))
      )
  ) THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'TEAM_GOVERNORATE_MISMATCH',
      'message', 'لا يمكن إنشاء الفريق لأن جميع اللاعبين يجب أن يكونوا من نفس محافظة الكابتن.'
    );
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.teams
    WHERE lower(trim(name)) = lower(v_name)
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Team name already exists');
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.team_members
    WHERE user_id = ANY(p_member_uids)
    GROUP BY user_id
    HAVING count(*) >= 3
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'A player has reached the maximum of 3 teams');
  END IF;

  -- Take all player locks up front in deterministic order, including the captain.
  PERFORM public.vsp_lock_team_policy_players(p_member_uids);

  INSERT INTO public.teams(
    name, bio, captain_id, logo_url, primary_color, secondary_color,
    governorate, preferred_formation, elo_rating, points, wins, draws, losses,
    matches_played, current_winning_streak, championships_won, is_active,
    is_blocked, is_verified, lifetime_xp, current_season_xp, current_shield,
    highest_historical_shield, previous_season_shield, immortal_count
  )
  VALUES(
    v_name,
    coalesce(p_data->>'bio', ''),
    v_caller,
    p_data->>'logo_url',
    coalesce(p_data->>'primary_color', '#FFFFFF'),
    coalesce(p_data->>'secondary_color', '#000000'),
    v_captain_governorate,
    coalesce(p_data->>'preferred_formation', '2-2-1'),
    1000, 0, 0, 0, 0, 0, 0, 0, true, false, false, 0, 0, 'none', 'none', 'none', 0
  )
  RETURNING id INTO v_team_id;

  INSERT INTO public.team_members(team_id, user_id)
  SELECT v_team_id, x
  FROM unnest(p_member_uids) x ORDER BY x;

  RETURN jsonb_build_object(
    'success', true,
    'team_id', v_team_id,
    'governorate', v_captain_governorate
  );
EXCEPTION WHEN SQLSTATE 'P0001' THEN
  IF SQLERRM IN ('TEAM_CAPTAIN_LIMIT_REACHED', 'TEAM_JOIN_LIMIT_REACHED', 'TEAM_CAPACITY_REACHED',
                'TEAM_TRANSFER_PREVIOUS_CAPTAIN_JOIN_LIMIT', 'TEAM_PLAYER_TOTAL_LIMIT_REACHED') THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
  END IF;
  RAISE;
END;
$function$;

CREATE OR REPLACE FUNCTION public.add_team_member_atomic(p_team_id uuid, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_role text;
  v_captain_id uuid;
  v_exists boolean;
  v_captain_governorate text;
  v_player_governorate text;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  SELECT role INTO v_role FROM public.users WHERE id = auth.uid();

  -- Lock the authoritative row before checking the captain so a departed
  -- captain cannot admit a player concurrently with a handover.
  SELECT captain_id INTO v_captain_id FROM public.teams WHERE id = p_team_id FOR UPDATE;
  IF NOT FOUND OR (v_captain_id IS DISTINCT FROM auth.uid()
      AND COALESCE(v_role, '') NOT IN ('admin','co_founder','cofounder','super_admin')) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Unauthorized');
  END IF;

  SELECT u.governorate
    INTO v_captain_governorate
  FROM public.teams t
  JOIN public.users u ON u.id = t.captain_id
  WHERE t.id = p_team_id;

  SELECT governorate INTO v_player_governorate
  FROM public.users
  WHERE id = p_user_id;

  IF v_captain_governorate IS NULL OR btrim(v_captain_governorate) = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'CAPTAIN_GOVERNORATE_REQUIRED', 'message', 'محافظة الكابتن غير محددة.');
  END IF;

  IF v_player_governorate IS NULL OR btrim(v_player_governorate) = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'PLAYER_GOVERNORATE_REQUIRED', 'message', 'لا يمكن إضافة لاعب بدون محافظة محددة.');
  END IF;

  IF lower(btrim(v_player_governorate)) <> lower(btrim(v_captain_governorate)) THEN
    RETURN jsonb_build_object('success', false, 'error', 'TEAM_GOVERNORATE_MISMATCH', 'message', 'لا يمكن إضافة اللاعب لأن محافظته مختلفة عن محافظة كابتن الفريق.');
  END IF;

  SELECT EXISTS(
    SELECT 1 FROM public.team_members
    WHERE team_id = p_team_id AND user_id = p_user_id
  ) INTO v_exists;

  IF v_exists THEN
    RETURN jsonb_build_object('success', true, 'already_member', true);
  END IF;

  IF (SELECT count(*) FROM public.team_members WHERE team_id = p_team_id) >= 8 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Team is full (max 8 players)');
  END IF;

  IF (SELECT count(*) FROM public.team_members WHERE user_id = p_user_id) >= 3 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Player reached maximum 3 teams');
  END IF;

  INSERT INTO public.team_members(team_id, user_id)
  VALUES(p_team_id, p_user_id);

  RETURN jsonb_build_object('success', true);
EXCEPTION WHEN SQLSTATE 'P0001' THEN
  IF SQLERRM IN ('TEAM_CAPTAIN_LIMIT_REACHED', 'TEAM_JOIN_LIMIT_REACHED', 'TEAM_CAPACITY_REACHED',
                'TEAM_TRANSFER_PREVIOUS_CAPTAIN_JOIN_LIMIT', 'TEAM_PLAYER_TOTAL_LIMIT_REACHED') THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
  END IF;
  RAISE;
END;
$function$;

CREATE OR REPLACE FUNCTION public.transfer_team_captaincy_atomic(p_team_id uuid, p_new_captain_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_role text;
  v_cap uuid;
  v_current_captain_governorate text;
  v_new_captain_governorate text;
  v_new_user record;
  v_now timestamptz := timezone('utc', now());
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  SELECT role INTO v_role FROM public.users WHERE id = auth.uid();
  SELECT captain_id INTO v_cap FROM public.teams WHERE id = p_team_id FOR UPDATE;

  IF v_cap IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'الفريق غير موجود.');
  END IF;

  IF v_cap <> auth.uid()
     AND COALESCE(v_role, '') NOT IN ('admin', 'co_founder', 'cofounder', 'super_admin') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Unauthorized: نقل شارة الكابتنة من صلاحية الكابتن الحالي فقط.');
  END IF;

  IF p_new_captain_id = v_cap THEN
    RETURN jsonb_build_object('success', false, 'error', 'أنت بالفعل كابتن هذا الفريق.');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.team_members
    WHERE team_id = p_team_id AND user_id = p_new_captain_id
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'اللاعب المحدد ليس عضواً في هذا الفريق.');
  END IF;

  SELECT * INTO v_new_user FROM public.users WHERE id = p_new_captain_id;
  IF NOT FOUND OR COALESCE(v_new_user.is_blocked, false) = true THEN
    RETURN jsonb_build_object('success', false, 'error', 'حساب اللاعب المحدد غير متاح أو محظور.');
  END IF;

  SELECT governorate INTO v_current_captain_governorate
  FROM public.users WHERE id = v_cap;

  v_new_captain_governorate := v_new_user.governorate;

  IF v_current_captain_governorate IS NULL OR btrim(v_current_captain_governorate) = ''
     OR v_new_captain_governorate IS NULL OR btrim(v_new_captain_governorate) = '' THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'CAPTAIN_GOVERNORATE_REQUIRED',
      'message', 'لا يمكن نقل الكابتنة بدون محافظة محددة.'
    );
  END IF;

  IF lower(btrim(v_current_captain_governorate)) <> lower(btrim(v_new_captain_governorate)) THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'CAPTAIN_GOVERNORATE_MISMATCH',
      'message', 'لا يمكن نقل الكابتنة إلى لاعب من محافظة مختلفة عن محافظة الفريق.'
    );
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.bookings
    WHERE status = 'confirmed'
      AND (player_team_id = p_team_id OR opponent_team_id = p_team_id)
      AND end_time > now()
  ) OR EXISTS (
    SELECT 1 FROM public.championships
    WHERE status IN ('open', 'ongoing')
      AND p_team_id::text = ANY(joined_teams::text[])
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'active_match_or_tournament_error');
  END IF;

  UPDATE public.teams
  SET captain_id = p_new_captain_id,
      captain_name = COALESCE(v_new_user.name, 'Captain'),
      captain_phone = COALESCE(v_new_user.phone, ''),
      captain_image_url = COALESCE(v_new_user.profile_image_url, ''),
      governorate = v_new_captain_governorate,
      updated_at = v_now
  WHERE id = p_team_id;

  INSERT INTO public.notifications (user_id, title, body, type, created_at)
  VALUES (
    p_new_captain_id,
    'شارة الكابتنة ⚽',
    'تم نقل شارة قيادة الفريق إليك رسمياً. يمكنك الآن إدارة الفريق وقائمة اللاعبين.',
    'team_transfer',
    v_now
  );

  RETURN jsonb_build_object(
    'success', true,
    'team_id', p_team_id,
    'new_captain_id', p_new_captain_id,
    'new_captain_name', v_new_user.name
  );
EXCEPTION WHEN SQLSTATE 'P0001' THEN
  IF SQLERRM IN ('TEAM_CAPTAIN_LIMIT_REACHED', 'TEAM_JOIN_LIMIT_REACHED', 'TEAM_CAPACITY_REACHED',
                'TEAM_TRANSFER_PREVIOUS_CAPTAIN_JOIN_LIMIT', 'TEAM_PLAYER_TOTAL_LIMIT_REACHED') THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
  END IF;
  RAISE;
END;
$function$;

COMMIT;
