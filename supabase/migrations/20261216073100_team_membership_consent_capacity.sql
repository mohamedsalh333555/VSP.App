-- Align roster capacities and bring the already-verified staging consent
-- contract into source control. Pending invitations do not reserve places.
-- This review does not change the one-captain team creation threshold.
-- Apply with the matching client after staging verification.

CREATE OR REPLACE FUNCTION public.vsp_team_roster_limit()
RETURNS integer
LANGUAGE sql
IMMUTABLE
SET search_path TO ''
AS $capacity$ SELECT 12 $capacity$;
REVOKE EXECUTE ON FUNCTION public.vsp_team_roster_limit() FROM PUBLIC, anon, authenticated;

CREATE TABLE IF NOT EXISTS public.team_membership_invitations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id uuid NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  invited_user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  invited_by uuid NOT NULL REFERENCES public.users(id),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','declined','cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  responded_at timestamptz,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '7 days')
);
CREATE INDEX IF NOT EXISTS team_membership_invite_recipient_idx
  ON public.team_membership_invitations(invited_user_id,status,created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS team_membership_one_pending_invite
  ON public.team_membership_invitations(team_id,invited_user_id) WHERE status = 'pending';

ALTER TABLE public.team_membership_invitations ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.team_membership_invitations FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.team_membership_invitations TO authenticated;
DROP POLICY IF EXISTS team_membership_invites_read ON public.team_membership_invitations;
CREATE POLICY team_membership_invites_read ON public.team_membership_invitations FOR SELECT TO authenticated
  USING ((invited_user_id = (select auth.uid())) OR EXISTS (
    SELECT 1 FROM public.teams t
    WHERE t.id = team_membership_invitations.team_id AND t.captain_id = (select auth.uid())
  ));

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
  v_member_uid uuid;
  v_captain_governorate text;
BEGIN
  IF v_caller IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  PERFORM set_config('vsp.system_override', 'true', true);

  v_count := coalesce(array_length(p_member_uids, 1), 0);
  v_name := trim(coalesce(p_data->>'name', ''));

  IF v_count < 1 OR v_count > public.vsp_team_roster_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'TEAM_ROSTER_LIMIT');
  END IF;

  IF cardinality(ARRAY(SELECT DISTINCT x FROM unnest(p_member_uids) x)) <> v_count THEN
    RETURN jsonb_build_object('success', false, 'error', 'Duplicate team member');
  END IF;

  IF p_member_uids[1] <> v_caller THEN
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

  -- Lock people in stable order before checking the existing three-team limit.
  FOR v_member_uid IN
    SELECT DISTINCT member_id FROM unnest(p_member_uids) AS u(member_id) ORDER BY member_id
  LOOP
    PERFORM pg_advisory_xact_lock(hashtextextended(v_member_uid::text, 740125));
  END LOOP;

  IF EXISTS (
    SELECT 1
    FROM public.team_members
    WHERE user_id = ANY(p_member_uids)
    GROUP BY user_id
    HAVING count(*) >= 3
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'A player has reached the maximum of 3 teams');
  END IF;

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
  FROM unnest(p_member_uids) x;

  RETURN jsonb_build_object(
    'success', true,
    'team_id', v_team_id,
    'governorate', v_captain_governorate
  );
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
  v_current_captain uuid;
  v_exists boolean;
  v_captain_governorate text;
  v_player_governorate text;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  SELECT role INTO v_role FROM public.users WHERE id = auth.uid();

  IF p_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'INVALID_TEAM_MEMBER');
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended(p_user_id::text, 740125));
  SELECT captain_id INTO v_current_captain FROM public.teams
  WHERE id = p_team_id FOR UPDATE;
  IF NOT FOUND OR (v_current_captain IS DISTINCT FROM auth.uid()
      AND coalesce(v_role, '') NOT IN ('admin','co_founder','cofounder','super_admin')) THEN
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

  IF (SELECT count(*) FROM public.team_members WHERE team_id = p_team_id) >= public.vsp_team_roster_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'TEAM_FULL');
  END IF;

  IF (SELECT count(*) FROM public.team_members WHERE user_id = p_user_id) >= 3 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Player reached maximum 3 teams');
  END IF;

  INSERT INTO public.team_members(team_id, user_id)
  VALUES(p_team_id, p_user_id);

  RETURN jsonb_build_object('success', true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.create_team_with_consent(p_data jsonb, p_member_uids uuid[] DEFAULT ARRAY[]::uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;
  IF cardinality(p_member_uids) <> 1 OR p_member_uids[1] IS DISTINCT FROM auth.uid() THEN
    RETURN jsonb_build_object(
      'success', false, 'error', 'TEAM_INVITATION_REQUIRED',
      'message', 'Create a team with its captain, then invite other players.'
    );
  END IF;
  RETURN public.create_team_atomic(p_data, p_member_uids);
END;
$function$;

CREATE OR REPLACE FUNCTION public.invite_team_member(p_team_id uuid, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_captain uuid;
  v_governorate text;
  v_user_governorate text;
  v_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;
  SELECT captain_id, governorate INTO v_captain, v_governorate
  FROM public.teams WHERE id = p_team_id FOR UPDATE;
  IF NOT FOUND OR v_captain IS DISTINCT FROM auth.uid() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Only the captain can invite players');
  END IF;
  IF p_user_id = auth.uid() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Captain is already a member');
  END IF;
  SELECT governorate INTO v_user_governorate
  FROM public.users WHERE id = p_user_id;
  IF NOT FOUND OR nullif(btrim(v_user_governorate), '') IS NULL
    OR lower(btrim(v_user_governorate)) IS DISTINCT FROM lower(btrim(v_governorate)) THEN
    RETURN jsonb_build_object('success', false, 'error', 'TEAM_GOVERNORATE_MISMATCH');
  END IF;
  IF EXISTS (SELECT 1 FROM public.team_members WHERE team_id = p_team_id AND user_id = p_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Already a member');
  END IF;
  IF (SELECT count(*) FROM public.team_members WHERE team_id = p_team_id) >= public.vsp_team_roster_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'TEAM_FULL');
  END IF;
  -- Expired pending invites must not block a new invitation.
  UPDATE public.team_membership_invitations
  SET status = 'cancelled', responded_at = now()
  WHERE team_id = p_team_id AND invited_user_id = p_user_id
    AND status = 'pending' AND expires_at <= now();
  INSERT INTO public.team_membership_invitations(team_id, invited_user_id, invited_by)
  VALUES (p_team_id, p_user_id, auth.uid())
  ON CONFLICT (team_id, invited_user_id) WHERE status = 'pending'
  DO UPDATE SET expires_at = EXCLUDED.expires_at
  RETURNING id INTO v_id;
  RETURN jsonb_build_object('success', true, 'invitation_id', v_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.respond_team_membership_invitation(p_invitation_id uuid, p_accept boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_invite public.team_membership_invitations%ROWTYPE;
  v_team_governorate text;
  v_user_governorate text;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  IF p_accept IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Choose whether to accept or decline');
  END IF;

  -- The advisory lock is scoped to this transaction and this player.
  -- Acquire it before the team row lock for consistent lock ordering.
  PERFORM pg_advisory_xact_lock(hashtextextended(auth.uid()::text, 740125));

  SELECT team_id INTO v_invite.team_id
  FROM public.team_membership_invitations
  WHERE id = p_invitation_id AND invited_user_id = auth.uid();
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invitation not found');
  END IF;

  SELECT governorate INTO v_team_governorate
  FROM public.teams WHERE id = v_invite.team_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Team not found');
  END IF;

  SELECT * INTO v_invite FROM public.team_membership_invitations
  WHERE id = p_invitation_id AND invited_user_id = auth.uid() FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invitation not found');
  END IF;
  IF v_invite.status <> 'pending' OR v_invite.expires_at <= now() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invitation is no longer pending');
  END IF;

  IF p_accept THEN
    SELECT governorate INTO v_user_governorate
    FROM public.users WHERE id = auth.uid();
    IF nullif(btrim(v_user_governorate), '') IS NULL
      OR lower(btrim(v_user_governorate)) IS DISTINCT FROM lower(btrim(v_team_governorate)) THEN
      RETURN jsonb_build_object('success', false, 'error', 'TEAM_GOVERNORATE_MISMATCH');
    END IF;
    IF EXISTS (
      SELECT 1 FROM public.team_members
      WHERE team_id = v_invite.team_id AND user_id = auth.uid()
    ) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Already a member');
    END IF;
    IF (SELECT count(*) FROM public.team_members WHERE team_id = v_invite.team_id) >= public.vsp_team_roster_limit() THEN
      RETURN jsonb_build_object('success', false, 'error', 'TEAM_FULL');
    END IF;
    IF (SELECT count(*) FROM public.team_members WHERE user_id = auth.uid()) >= 3 THEN
      RETURN jsonb_build_object('success', false, 'error', 'Player reached maximum teams');
    END IF;
    INSERT INTO public.team_members(team_id, user_id)
    VALUES (v_invite.team_id, auth.uid());
  END IF;

  UPDATE public.team_membership_invitations
  SET status = CASE WHEN p_accept THEN 'accepted' ELSE 'declined' END,
      responded_at = now()
  WHERE id = p_invitation_id;
  RETURN jsonb_build_object('success', true, 'accepted', p_accept, 'team_id', v_invite.team_id);
END;
$function$;

-- Existing legacy function ACLs are left intact for staggered client rollout.
REVOKE EXECUTE ON FUNCTION public.create_team_with_consent(jsonb, uuid[]) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.invite_team_member(uuid, uuid) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.respond_team_membership_invitation(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_team_with_consent(jsonb, uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.invite_team_member(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.respond_team_membership_invitation(uuid, boolean) TO authenticated;
