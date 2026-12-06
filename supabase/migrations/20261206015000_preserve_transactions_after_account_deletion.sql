-- Preserve the financial transaction when its authentication account is deleted.
-- No historical record updates occur until a later account deletion. This does
-- not anonymize provider references, free-text, booking relationships or JSON
-- metadata, which need their own approved retention and access policy.
DO $vsp_financial_retention$
DECLARE
  v_fk pg_constraint%ROWTYPE;
  v_user_key smallint;
  v_auth_key smallint;
  v_not_null boolean;
BEGIN
  PERFORM set_config('lock_timeout', '1500ms', true);
  -- Fail closed on unexpected schema rather than replacing a different FK.
  SELECT attnum, attnotnull INTO v_user_key, v_not_null
  FROM pg_attribute
  WHERE attrelid = 'public.transactions'::regclass AND attname = 'user_id'
    AND NOT attisdropped;
  SELECT attnum INTO v_auth_key
  FROM pg_attribute
  WHERE attrelid = 'auth.users'::regclass AND attname = 'id'
    AND NOT attisdropped;
  SELECT * INTO v_fk
  FROM pg_constraint
  WHERE conrelid = 'public.transactions'::regclass
    AND conname = 'transactions_user_id_fkey';

  IF v_not_null IS DISTINCT FROM false
     OR v_fk.contype IS DISTINCT FROM 'f'
     OR v_fk.confrelid IS DISTINCT FROM 'auth.users'::regclass
     OR v_user_key IS NULL OR v_auth_key IS NULL
     OR v_fk.conkey IS DISTINCT FROM ARRAY[v_user_key]
     OR v_fk.confkey IS DISTINCT FROM ARRAY[v_auth_key]
     OR v_fk.confupdtype IS DISTINCT FROM 'a'
     OR v_fk.confmatchtype IS DISTINCT FROM 's'
     OR v_fk.condeferrable
     OR NOT v_fk.convalidated THEN
    RAISE EXCEPTION 'Unexpected transaction account FK; migration not applied';
  END IF;
  IF v_fk.confdeltype = 'n' THEN RETURN; END IF;
  IF v_fk.confdeltype IS DISTINCT FROM 'c' THEN
    RAISE EXCEPTION 'Unexpected transaction delete action; migration not applied';
  END IF;

  ALTER TABLE public.transactions
    DROP CONSTRAINT transactions_user_id_fkey,
    ADD CONSTRAINT transactions_user_id_fkey
      FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
END;
$vsp_financial_retention$;
