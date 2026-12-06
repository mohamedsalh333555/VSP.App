-- Dormant until a reviewed exact document (and supported locale) is published
-- by the operator. Never infer agreement from sign-up or privacy/marketing.
BEGIN;
CREATE TABLE public.vsp_terms_releases (
  release_id text PRIMARY KEY CHECK (release_id ~ '^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$'),
  state text NOT NULL DEFAULT 'draft' CHECK (state IN ('draft', 'current', 'retired')),
  published_at timestamptz,
  CHECK (state = 'draft' OR published_at IS NOT NULL)
);
CREATE UNIQUE INDEX vsp_one_current_terms_release ON public.vsp_terms_releases(state) WHERE state = 'current';

CREATE TABLE public.vsp_terms_documents (
  release_id text NOT NULL REFERENCES public.vsp_terms_releases(release_id) ON DELETE RESTRICT,
  locale text NOT NULL CHECK (locale IN ('ar', 'en')),
  document_url text NOT NULL CHECK (length(document_url) <= 2048 AND document_url LIKE 'https://%'),
  document_sha256 text NOT NULL CHECK (document_sha256 ~ '^[0-9a-f]{64}$'),
  PRIMARY KEY (release_id, locale),
  UNIQUE (release_id, locale, document_sha256)
);
CREATE TABLE public.vsp_terms_acceptances (
  actor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  release_id text NOT NULL,
  locale text NOT NULL,
  document_sha256 text NOT NULL,
  accepted_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  PRIMARY KEY (actor_id, release_id),
  FOREIGN KEY(release_id, locale, document_sha256)
    REFERENCES public.vsp_terms_documents(release_id, locale, document_sha256) ON DELETE RESTRICT
);
ALTER TABLE public.vsp_terms_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vsp_terms_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vsp_terms_acceptances ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.vsp_terms_releases, public.vsp_terms_documents, public.vsp_terms_acceptances
FROM PUBLIC, anon, authenticated, service_role;

CREATE FUNCTION public.get_vsp_terms_offer(p_locale text)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO pg_catalog, pg_temp AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_response jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = '42501', MESSAGE = 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_locale IS NULL OR p_locale NOT IN ('ar', 'en') THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'UNSUPPORTED_LOCALE';
  END IF;
  SELECT jsonb_build_object(
    'status', 'available', 'release_id', r.release_id, 'locale', d.locale,
    'document_url', d.document_url, 'document_sha256', d.document_sha256,
    'already_accepted', a.actor_id IS NOT NULL
  ) INTO v_response
  FROM public.vsp_terms_releases r JOIN public.vsp_terms_documents d
    ON d.release_id = r.release_id AND d.locale = p_locale
  LEFT JOIN public.vsp_terms_acceptances a ON a.release_id = r.release_id AND a.actor_id = v_actor
  WHERE r.state = 'current' AND r.published_at <= statement_timestamp();
  RETURN COALESCE(v_response, jsonb_build_object('status', 'unavailable'));
END;
$$;

CREATE FUNCTION public.record_vsp_terms_acceptance(
  p_release_id text, p_locale text, p_document_sha256 text
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO pg_catalog, pg_temp AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_status text;
  v_published_at timestamptz;
  v_digest text;
  v_receipt public.vsp_terms_acceptances%ROWTYPE;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = '42501', MESSAGE = 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_release_id IS NULL OR p_release_id !~ '^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$'
     OR p_locale IS NULL OR p_locale NOT IN ('ar', 'en')
     OR p_document_sha256 IS NULL OR p_document_sha256 !~ '^[0-9a-f]{64}$' THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'INVALID_TERMS_ACCEPTANCE';
  END IF;
  SELECT r.state, r.published_at, d.document_sha256 INTO v_status, v_published_at, v_digest
  FROM public.vsp_terms_releases r JOIN public.vsp_terms_documents d
    ON d.release_id = r.release_id AND d.locale = p_locale
  WHERE r.release_id = p_release_id FOR SHARE OF r, d;
  IF NOT FOUND OR v_digest IS DISTINCT FROM p_document_sha256 THEN
    RETURN jsonb_build_object('status', 'document_mismatch');
  END IF;
  SELECT a.* INTO v_receipt FROM public.vsp_terms_acceptances a
  WHERE a.actor_id = v_actor AND a.release_id = p_release_id;
  IF NOT FOUND THEN
    IF v_status <> 'current' OR v_published_at > statement_timestamp() THEN
      RETURN jsonb_build_object('status', 'refresh_required');
    END IF;
    INSERT INTO public.vsp_terms_acceptances(actor_id, release_id, locale, document_sha256)
    VALUES(v_actor, p_release_id, p_locale, p_document_sha256)
    ON CONFLICT(actor_id, release_id) DO NOTHING;
    SELECT a.* INTO STRICT v_receipt FROM public.vsp_terms_acceptances a
    WHERE a.actor_id = v_actor AND a.release_id = p_release_id;
  END IF;
  RETURN jsonb_build_object(
    'status', 'accepted', 'release_id', v_receipt.release_id, 'locale', v_receipt.locale,
    'document_sha256', v_receipt.document_sha256, 'accepted_at', v_receipt.accepted_at
  );
END;
$$;
REVOKE ALL ON FUNCTION public.get_vsp_terms_offer(text),
  public.record_vsp_terms_acceptance(text, text, text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_vsp_terms_offer(text),
  public.record_vsp_terms_acceptance(text, text, text) TO authenticated;
COMMIT;
