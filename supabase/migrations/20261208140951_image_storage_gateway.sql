-- Phase 1: independent of client cutover. No changes to existing business tables
-- or their policies. Existing buckets are never dropped or made more public.
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('banners', 'banners', true, 1048576, ARRAY['image/webp'])
ON CONFLICT (id) DO NOTHING;

CREATE TABLE public.vsp_image_uploads (
    bucket text NOT NULL CHECK (bucket IN ('profile-pictures', 'stadium-images', 'banners', 'owner_documents')),
    object_path text NOT NULL,
    uploader_id uuid NOT NULL,
    canonical_url text UNIQUE CHECK (canonical_url ~ '^https://[a-z0-9]{20}\.supabase\.co/storage/v1/object/(public|authenticated)/'),
    ready_at timestamptz,
    retired_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (bucket, object_path)
);
ALTER TABLE public.vsp_image_uploads ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.vsp_image_uploads FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.vsp_image_uploads TO service_role;
CREATE INDEX vsp_image_uploads_rate_idx ON public.vsp_image_uploads (uploader_id, created_at DESC);

CREATE FUNCTION public.vsp_reserve_image_upload(p_bucket text, p_path text, p_actor uuid, p_url text)
RETURNS boolean
LANGUAGE plpgsql
SET search_path = ''
AS $function$
BEGIN
    PERFORM pg_advisory_xact_lock(hashtextextended('vsp-image:' || p_actor::text, 0));
    IF (SELECT count(*) FROM public.vsp_image_uploads
          WHERE uploader_id = p_actor AND created_at > now() - interval '1 minute') >= 30
       OR (SELECT count(*) FROM public.vsp_image_uploads
          WHERE uploader_id = p_actor AND created_at > now() - interval '24 hours') >= 120 THEN
        RETURN false;
    END IF;
    INSERT INTO public.vsp_image_uploads (bucket, object_path, uploader_id, canonical_url)
    VALUES (p_bucket, p_path, p_actor, p_url);
    RETURN true;
END
$function$;
REVOKE ALL ON FUNCTION public.vsp_reserve_image_upload(text, text, uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.vsp_reserve_image_upload(text, text, uuid, text) TO service_role;

CREATE FUNCTION public.vsp_image_can_remove(p_bucket text, p_path text)
RETURNS boolean
LANGUAGE plpgsql
SET search_path = ''
AS $function$
DECLARE
    table_name text;
    found_ref boolean;
BEGIN
    -- Delete only proven gateway uploads. Unknown files, including old admin or
    -- brand assets, must go through the separately reviewed inventory process.
    PERFORM 1 FROM public.vsp_image_uploads
    WHERE bucket = p_bucket AND object_path = p_path
    FOR UPDATE;
    IF NOT FOUND THEN
        RETURN false;
    END IF;
    -- Some optional modules are absent in isolated environments. Search the
    -- whole row in each present base table to cover scalar, array, and JSON
    -- refs (including snapshots and private document entries).
    FOR table_name IN
        SELECT c.relname::text FROM pg_catalog.pg_class c
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p')
          AND c.relname IN (
            'users', 'owner_documents', 'reports', 'stadiums', 'courts', 'facilities',
            'teams', 'banners', 'promotions', 'app_config', 'app_settings', 'championships',
            'reviews', 'bookings', 'booking_public_feed', 'notifications',
            'messages', 'chat_messages', 'support_tickets', 'support_ticket_messages',
            'vsp_1v1_tournament_players', 'vsp_1vs1_players', 'team_achievements'
          )
    LOOP
        EXECUTE format('SELECT EXISTS (SELECT 1 FROM public.%I AS r WHERE strpos(to_jsonb(r)::text, $1) > 0)', table_name)
        INTO found_ref USING p_path;
        IF found_ref THEN
            RETURN false;
        END IF;
    END LOOP;
    UPDATE public.vsp_image_uploads
    SET retired_at = coalesce(retired_at, now())
    WHERE bucket = p_bucket AND object_path = p_path;
    RETURN true;
END
$function$;
REVOKE ALL ON FUNCTION public.vsp_image_can_remove(text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.vsp_image_can_remove(text, text) TO service_role;
