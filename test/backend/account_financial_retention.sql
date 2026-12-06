-- Run with psql from this file, on a fresh disposable PostgreSQL database:
--   psql -X -v ON_ERROR_STOP=1 ... -f test/backend/account_financial_retention.sql
-- Creation deliberately fails on an existing Supabase database.
BEGIN;
CREATE SCHEMA auth;
CREATE ROLE vsp_fixture_authenticated;
CREATE TABLE auth.users (id uuid PRIMARY KEY);
CREATE TABLE public.transactions (
  id int PRIMARY KEY,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  amount numeric(10,2) NOT NULL,
  status text NOT NULL,
  reference_number text UNIQUE NOT NULL
);
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE
AS $$ SELECT current_setting('request.jwt.claim.sub', true)::uuid $$;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
GRANT USAGE ON SCHEMA auth TO vsp_fixture_authenticated;
GRANT SELECT ON public.transactions TO vsp_fixture_authenticated;
CREATE POLICY vsp_fixture_own_read ON public.transactions FOR SELECT
TO vsp_fixture_authenticated USING (user_id = auth.uid());

INSERT INTO auth.users VALUES
   ('aaaaaaaa-0000-4000-8000-000000000001'),
   ('aaaaaaaa-0000-4000-8000-000000000002');
INSERT INTO public.transactions VALUES
   (1, 'aaaaaaaa-0000-4000-8000-000000000001', 210.05, 'paid', 'fixture-A'),
   (2, 'aaaaaaaa-0000-4000-8000-000000000002', 105.01, 'refunded', 'fixture-B');

\ir ../../supabase/migrations/20261206015000_preserve_transactions_after_account_deletion.sql
\ir ../../supabase/migrations/20261206015000_preserve_transactions_after_account_deletion.sql

DELETE FROM auth.users WHERE id = 'aaaaaaaa-0000-4000-8000-000000000001';
DO $check$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.transactions WHERE id = 1 AND user_id IS NULL
    AND amount = 210.05 AND status = 'paid' AND reference_number = 'fixture-A') THEN
    RAISE EXCEPTION 'Account deletion lost or changed retained transaction';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.transactions WHERE id = 2
    AND user_id = 'aaaaaaaa-0000-4000-8000-000000000002'
    AND amount = 105.01 AND status = 'refunded' AND reference_number = 'fixture-B') THEN
    RAISE EXCEPTION 'Another user’s transaction changed';
  END IF;
END;
$check$;
SET LOCAL ROLE vsp_fixture_authenticated;
SELECT set_config('request.jwt.claim.sub', 'aaaaaaaa-0000-4000-8000-000000000002', true);
DO $rls$
BEGIN
  IF EXISTS (SELECT 1 FROM public.transactions WHERE id = 1)
     OR NOT EXISTS (SELECT 1 FROM public.transactions WHERE id = 2) THEN
    RAISE EXCEPTION 'Private transaction visibility changed';
  END IF;
END;
$rls$;
ROLLBACK;
