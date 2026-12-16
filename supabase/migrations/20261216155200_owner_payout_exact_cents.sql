-- Source-only candidate. Review against the target RPC before a separately approved rollout.
-- Preserve the existing numeric rounding and permissions; remove the one-piaster buffer.
DO $migration$
DECLARE
  v_rpc regprocedure := to_regprocedure('public.request_owner_payout_settlement_atomic(uuid,numeric,text,text)');
  v_source text;
  v_ddl text;
  v_expected text := '3be80ac537fcf061bfdcfdc0556fe4ce';
  v_before_amount text := ' if p_amount is null or p_amount<=0 then';
  v_after_amount text := E' p_amount:=round(p_amount,2);\n if p_amount is null or p_amount::text in (''NaN'',''Infinity'',''-Infinity'') or p_amount<=0 then';
  v_before_balance text := ' if round(p_amount,2)>round(v_available_balance,2)+0.01 then';
  v_after_balance text := E' v_available_balance:=round(v_available_balance,2);\n if p_amount>v_available_balance then';
BEGIN
  IF v_rpc IS NULL THEN
    RAISE EXCEPTION 'Missing owner payout request RPC; stop and reconcile migration history';
  END IF;
  SELECT prosrc, pg_get_functiondef(oid) INTO STRICT v_source, v_ddl
  FROM pg_proc WHERE oid = v_rpc;
  IF md5(v_source) <> v_expected
     OR strpos(v_source, v_before_amount) = 0
     OR strpos(v_source, v_before_balance) = 0 THEN
    RAISE EXCEPTION 'Unexpected owner payout request RPC source; stop and review the target definition';
  END IF;
  EXECUTE replace(replace(v_ddl, v_before_amount, v_after_amount), v_before_balance, v_after_balance);
END
$migration$;
