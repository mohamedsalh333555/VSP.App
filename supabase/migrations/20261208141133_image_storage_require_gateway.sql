-- Phase 2: apply only after the gateway is deployed and each active client uses
-- it. Tightens writes even when older permissive policies remain in place.
-- Preserves all SELECT policies, true private file reads and unrelated buckets.
CREATE POLICY vsp_image_gateway_only_insert ON storage.objects
AS RESTRICTIVE FOR INSERT TO anon, authenticated
WITH CHECK (bucket_id NOT IN ('profile-pictures', 'stadium-images', 'banners', 'owner_documents'));

CREATE POLICY vsp_image_gateway_only_update ON storage.objects
AS RESTRICTIVE FOR UPDATE TO anon, authenticated
USING (bucket_id NOT IN ('profile-pictures', 'stadium-images', 'banners', 'owner_documents'))
WITH CHECK (bucket_id NOT IN ('profile-pictures', 'stadium-images', 'banners', 'owner_documents'));

CREATE POLICY vsp_image_gateway_only_delete ON storage.objects
AS RESTRICTIVE FOR DELETE TO anon, authenticated
USING (bucket_id NOT IN ('profile-pictures', 'stadium-images', 'banners', 'owner_documents'));

UPDATE storage.buckets
SET allowed_mime_types = ARRAY['image/webp'],
    file_size_limit = 1048576
WHERE id IN ('profile-pictures', 'stadium-images', 'banners');

UPDATE storage.buckets
SET allowed_mime_types = ARRAY['image/webp', 'application/pdf'],
    file_size_limit = 10485760
WHERE id = 'owner_documents';

-- Bind managed image references to a ready asset in this database, not just a
-- well-shaped URL. The row lock serializes new attachments against retirement.
CREATE SCHEMA IF NOT EXISTS vsp_image_private;
REVOKE ALL ON SCHEMA vsp_image_private FROM PUBLIC, anon, authenticated;

CREATE FUNCTION vsp_image_private.guard_vsp_image_reference()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    row_new jsonb := to_jsonb(NEW);
    row_old jsonb;
    next_value jsonb;
    prior_value jsonb;
    field_path text[] := string_to_array(TG_ARGV[0], '.');
    image_ref text;
    expected_owner text := row_new ->> nullif(TG_ARGV[2], '');
    verified_ref boolean;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        row_old := to_jsonb(OLD);
    END IF;
    next_value := row_new #> field_path;
    prior_value := row_old #> field_path;
    IF next_value IS NULL OR next_value = 'null'::jsonb OR next_value IS NOT DISTINCT FROM prior_value THEN
        RETURN NEW;
    END IF;
    IF jsonb_typeof(next_value) <> 'array' THEN
        next_value := jsonb_build_array(next_value);
    END IF;
    FOR image_ref IN SELECT t.value FROM jsonb_array_elements_text(next_value) AS t(value) ORDER BY t.value
    LOOP
        IF nullif(trim(image_ref), '') IS NULL OR (jsonb_typeof(prior_value) = 'array' AND prior_value ? image_ref) THEN
            CONTINUE;
        END IF;
        -- OAuth provider avatar links, not uploads: only allow the exact Google
        -- picture that Auth verified for the same profile, not client metadata.
        IF TG_TABLE_NAME = 'users' AND TG_ARGV[0] = 'profile_image_url'
            AND image_ref ~ '^https://lh[0-9]+\.googleusercontent\.com/'
            AND to_regclass('auth.identities') IS NOT NULL
        THEN
            EXECUTE 'SELECT EXISTS (SELECT FROM auth.identities WHERE user_id = $1::uuid AND provider = ''google''
                 AND coalesce(identity_data->>''picture'', identity_data->>''avatar_url'') = $2)'
            INTO verified_ref USING expected_owner, image_ref;
            IF verified_ref THEN
                CONTINUE;
            END IF;
        END IF;
        PERFORM 1 FROM public.vsp_image_uploads AS v
        WHERE v.canonical_url = image_ref
            AND v.ready_at IS NOT NULL AND v.retired_at IS NULL
            AND v.bucket = TG_ARGV[1]
            AND v.object_path ~ TG_ARGV[3]
            AND (TG_ARGV[2] = '' OR v.uploader_id::text = expected_owner)
        FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'image_reference_not_verified' USING ERRCODE = '23514';
        END IF;
    END LOOP;
    RETURN NEW;
END
$function$;
REVOKE ALL ON FUNCTION vsp_image_private.guard_vsp_image_reference() FROM PUBLIC, anon, authenticated;

DO $triggers$
DECLARE
    r record;
BEGIN
    FOR r IN SELECT * FROM (VALUES
        ('users', 'profile_image_url', 'profile-pictures', 'id', '^[^/]+/avatar/'),
        ('users', 'additional_data.verificationDocuments.nationalIdUrl', 'owner_documents', 'id', '^[^/]+/documents/'),
        ('users', 'additional_data.verificationDocuments.nationalIdFrontUrl', 'owner_documents', 'id', '^[^/]+/documents/'),
        ('users', 'additional_data.verificationDocuments.nationalIdBackUrl', 'owner_documents', 'id', '^[^/]+/documents/'),
        ('users', 'additional_data.verificationDocuments.commercialRegisterUrl', 'owner_documents', 'id', '^[^/]+/documents/'),
        ('users', 'additional_data.verificationDocuments.taxCardUrl', 'owner_documents', 'id', '^[^/]+/documents/'),
        ('users', 'additional_data.verificationDocuments.stadiumOwnershipProofUrl', 'owner_documents', 'id', '^[^/]+/documents/'),
        ('owner_documents', 'file_url', 'owner_documents', 'owner_id', '^[^/]+/documents/'),
        ('bookings', 'dispute_photo_url', 'owner_documents', '', '^[^/]+/disputes/'),
        ('teams', 'logo_url', 'profile-pictures', 'captain_id', '^teams/[^/]+/logos/'),
        ('stadiums', 'image_url', 'stadium-images', 'owner_id', '^[^/]+/stadiums/images/'),
        ('stadiums', 'features.allImages', 'stadium-images', 'owner_id', '^[^/]+/stadiums/images/'),
        ('stadiums', 'images', 'stadium-images', 'owner_id', '^[^/]+/stadiums/images/'),
        ('courts', 'image_url', 'stadium-images', 'owner_id', '^[^/]+/stadiums/images/'),
        ('courts', 'features.allImages', 'stadium-images', 'owner_id', '^[^/]+/stadiums/images/'),
        ('courts', 'images', 'stadium-images', 'owner_id', '^[^/]+/stadiums/images/'),
        ('facilities', 'images', 'stadium-images', 'owner_id', '^[^/]+/stadiums/images/'),
        ('banners', 'image_url', 'banners', '', '^[^/]+/banners/')
    ) AS m(tbl, field, bucket, owner_col, object_pattern)
    LOOP
        IF EXISTS (
            SELECT 1
            FROM pg_catalog.pg_class c
            JOIN pg_catalog.pg_namespace n ON c.relnamespace = n.oid
            JOIN pg_catalog.pg_attribute a ON a.attrelid = c.oid
            WHERE n.nspname = 'public' AND c.relname = r.tbl
              AND c.relkind IN ('r', 'p') AND a.attname = split_part(r.field, '.', 1)
              AND NOT a.attisdropped
        ) THEN
            EXECUTE format(
                'CREATE TRIGGER %I BEFORE INSERT OR UPDATE ON public.%I
                 FOR EACH ROW EXECUTE FUNCTION vsp_image_private.guard_vsp_image_reference(%L, %L, %L, %L)',
                'vsp_verify_image_' || left(md5(r.field), 16), r.tbl, r.field, r.bucket, r.owner_col, r.object_pattern
            );
        END IF;
    END LOOP;
END
$triggers$;
