-- Leaving never deletes a team. Keep departure history separate from the
-- current roster and do not grant client access to historical identities.
CREATE TABLE IF NOT EXISTS public.team_roster_departures (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id uuid NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  former_member_id uuid REFERENCES public.users(id) ON DELETE SET NULL,
  actor_id uuid REFERENCES public.users(id) ON DELETE SET NULL,
  successor_id uuid REFERENCES public.users(id) ON DELETE SET NULL,
  former_member_joined_at timestamptz,
  was_captain boolean NOT NULL,
  occurred_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.team_roster_departures ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.team_roster_departures FROM PUBLIC, anon, authenticated;
CREATE INDEX IF NOT EXISTS team_roster_departures_by_team
  ON public.team_roster_departures(team_id, occurred_at DESC);

CREATE OR REPLACE FUNCTION public.remove_team_member_atomic(p_team_id uuid, p_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role text;
  v_team public.teams%ROWTYPE;
  v_next public.users%ROWTYPE;
  v_joined_at timestamptz;
  v_override text;
BEGIN
  IF v_actor IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;
  IF p_team_id IS NULL OR p_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'INVALID_TEAM_MEMBER');
  END IF;

  SELECT role INTO v_role FROM public.users WHERE id = v_actor;
  -- Same lock order as invitation acceptance: member, then team.
  PERFORM pg_advisory_xact_lock(hashtextextended(p_user_id::text, 740125));
  SELECT * INTO v_team FROM public.teams WHERE id = p_team_id FOR UPDATE;
  IF NOT FOUND OR v_team.captain_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Team not found');
  END IF;
  IF v_actor <> p_user_id AND v_team.captain_id <> v_actor
      AND coalesce(v_role, '') NOT IN ('admin', 'co_founder', 'cofounder', 'super_admin') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Unauthorized');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.bookings WHERE status = 'confirmed'
      AND (player_team_id = p_team_id OR opponent_team_id = p_team_id)
      AND end_time > now()
  ) OR EXISTS (
    SELECT 1 FROM public.championships WHERE status IN ('open', 'ongoing')
      AND p_team_id::text = ANY(coalesce(joined_teams, ARRAY[]::text[]))
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'active_match_or_tournament_error');
  END IF;

  SELECT joined_at INTO v_joined_at FROM public.team_members
  WHERE team_id = p_team_id AND user_id = p_user_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Player is not a member of this team');
  END IF;

  IF v_team.captain_id = p_user_id THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.team_members WHERE team_id = p_team_id AND user_id <> p_user_id
    ) THEN
      RETURN jsonb_build_object('success', false, 'error', 'team_last_member');
    END IF;
    SELECT u.* INTO v_next
    FROM public.team_members m JOIN public.users u ON u.id = m.user_id
    WHERE m.team_id = p_team_id AND m.user_id <> p_user_id
        AND NOT coalesce(u.is_blocked, false)
        AND nullif(btrim(u.governorate), '') IS NOT NULL
        AND lower(btrim(u.governorate)) = lower(btrim(v_team.governorate))
    ORDER BY m.joined_at ASC NULLS LAST, m.user_id ASC
    LIMIT 1;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'error', 'team_no_eligible_successor');
    END IF;
    v_override := current_setting('vsp.system_override', true);
    PERFORM set_config('vsp.system_override', 'true', true);
    UPDATE public.teams SET captain_id = v_next.id, captain_name = v_next.name,
      captain_phone = v_next.phone, captain_image_url = v_next.profile_image_url,
      updated_at = now()
    WHERE id = p_team_id;
    PERFORM set_config('vsp.system_override', coalesce(v_override, ''), true);
  END IF;

  DELETE FROM public.team_members WHERE team_id = p_team_id AND user_id = p_user_id;
  -- Some environments do not yet have the paired consent migration.
  IF to_regclass('public.team_membership_invitations') IS NOT NULL THEN
    UPDATE public.team_membership_invitations SET status = 'cancelled', responded_at = now()
    WHERE team_id = p_team_id AND status = 'pending'
      AND (invited_user_id = p_user_id OR (v_next.id IS NOT NULL AND invited_by = p_user_id));
  END IF;
  INSERT INTO public.team_roster_departures(
    team_id, former_member_id, actor_id, successor_id, former_member_joined_at, was_captain
  ) VALUES (p_team_id, p_user_id, v_actor, v_next.id, v_joined_at, v_next.id IS NOT NULL);

  RETURN jsonb_build_object('success', true, 'captain_transferred', v_next.id IS NOT NULL,
    'new_captain_id', v_next.id, 'team_disbanded', false);
END;
$function$;
REVOKE ALL ON FUNCTION public.remove_team_member_atomic(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_team_member_atomic(uuid, uuid) TO authenticated, service_role;
