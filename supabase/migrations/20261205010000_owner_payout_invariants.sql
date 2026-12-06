-- VSP owner payouts: exact balances and idempotent recorded transfers.
-- Coordinate required transfer reference in admin UI before production promotion.
BEGIN;

-- These guard and balance routines must already exist in the target environment.
DO $prereqs$
BEGIN
  IF to_regprocedure('public.require_active_admin_actor()') IS NULL
     OR to_regprocedure('public.get_owner_financial_summary(uuid)') IS NULL THEN
    RAISE EXCEPTION 'Owner payout migration prerequisites are missing';
  END IF;
END;
$prereqs$;

CREATE OR REPLACE FUNCTION public.admin_record_payout_settlement_atomic(p_owner_id uuid, p_amount numeric, p_payment_method text, p_reference text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
 v_caller_role text; v_owner record; v_summary jsonb; v_available numeric; v_reference text;
 v_tx_id uuid:=gen_random_uuid(); v_settlement_id uuid; v_destination text; v_now timestamptz:=timezone('utc',now());
 v_existing record; v_method text:=lower(trim(coalesce(p_payment_method,'')));
BEGIN
  PERFORM public.require_active_admin_actor();

 IF coalesce(auth.role(),'')<>'service_role' THEN
  SELECT role INTO v_caller_role FROM public.users WHERE id=auth.uid();
  IF coalesce(v_caller_role,'') NOT IN ('admin','co_founder','cofounder','super_admin') THEN
   RETURN jsonb_build_object('success',false,'error','Unauthorized: Admin access required');
  END IF;
 END IF;
 IF p_amount IS NULL OR p_amount::text IN ('NaN','Infinity','-Infinity') OR round(p_amount,2)<=0 THEN
  RETURN jsonb_build_object('success',false,'error','Invalid payout amount');
 END IF;
 v_reference:=nullif(btrim(coalesce(p_reference,'')),'');
 IF v_reference IS NULL THEN RETURN jsonb_build_object('success',false,'error','Transfer reference is required'); END IF;
 IF v_method NOT IN ('vodafone_cash','instapay','bank_transfer') THEN
  RETURN jsonb_build_object('success',false,'error','Unsupported payout method');
 END IF;
 -- Serialize the same reference across owners before any owner balance lock.
 PERFORM pg_advisory_xact_lock(hashtextextended('vsp:owner-payout:'||v_reference,0));
 SELECT * INTO v_owner FROM public.users WHERE id=p_owner_id AND role IN ('owner','admin','co_founder','cofounder','super_admin') FOR UPDATE;
 IF NOT FOUND THEN RETURN jsonb_build_object('success',false,'error','Owner not found'); END IF;

 SELECT t.id,t.user_id,t.amount,t.payment_method,t.metadata INTO v_existing
 FROM public.transactions t
 WHERE t.type IN ('payout','payout_disbursed') AND btrim(t.reference_number)=v_reference AND t.status='completed'
 ORDER BY t.id LIMIT 1;
 IF FOUND THEN
  IF v_existing.user_id=p_owner_id AND round(v_existing.amount,2)=round(p_amount,2)
    AND lower(btrim(coalesce(v_existing.payment_method,'')))=v_method THEN
   RETURN jsonb_build_object('success',true,'idempotent',true,'transaction_id',v_existing.id,
     'settlement_id',v_existing.metadata->>'settlement_id','reference_number',v_reference,'amount',round(p_amount,2));
  END IF;
  RETURN jsonb_build_object('success',false,'error','Payout reference already belongs to another transaction');
 END IF;

 v_summary:=public.get_owner_financial_summary(p_owner_id);
 IF coalesce((v_summary->>'success')::boolean,false) IS NOT TRUE THEN
  RETURN jsonb_build_object('success',false,'error',coalesce(v_summary->>'error','Owner financial summary unavailable'));
 END IF;
 v_available:=round(coalesce((v_summary->>'available_balance')::numeric,0),2);
 IF round(p_amount,2)>v_available THEN
  RETURN jsonb_build_object('success',false,'error','Payout exceeds authoritative owner available balance','available_balance',v_available,'requested_amount',p_amount);
 END IF;

 v_destination:=CASE v_method
  WHEN 'vodafone_cash' THEN coalesce(v_owner.p2p_vodafone,'')
  WHEN 'instapay' THEN coalesce(v_owner.p2p_instapay,'')
  WHEN 'bank_transfer' THEN coalesce(v_owner.p2p_bank,'')
  ELSE coalesce(v_owner.p2p_vodafone,v_owner.p2p_instapay,v_owner.p2p_bank,'')
 END;
 IF nullif(trim(coalesce(v_destination,'')),'') IS NULL THEN RETURN jsonb_build_object('success',false,'error','Owner payout destination is missing'); END IF;

 INSERT INTO public.transactions(id,user_id,amount,type,status,payment_method,reference_number,description,metadata,created_at,updated_at)
 VALUES(v_tx_id,p_owner_id,round(p_amount,2),'payout_disbursed','completed',v_method,v_reference,
 'تسوية أرباح مالك ملعب من إدارة VSP',jsonb_build_object('server_recorded_at',v_now,'destination',v_destination),v_now,v_now);

 INSERT INTO public.payout_settlements(owner_id,amount,method,destination,status,admin_notes,created_at,updated_at)
 VALUES(p_owner_id,round(p_amount,2),v_method,v_destination,'completed','Ref: '||v_reference,v_now,v_now)
 RETURNING id INTO v_settlement_id;

 UPDATE public.transactions SET metadata=metadata||jsonb_build_object('settlement_id',v_settlement_id) WHERE id=v_tx_id;

 INSERT INTO public.notifications(user_id,title,body,type,created_at)
 VALUES(p_owner_id,'تم تحويل أرباحك بنجاح! 💸','تم إرسال مبلغ '||round(p_amount,2)||' ج.م عبر '||
 v_method||' برقم مرجع: '||v_reference,'info',v_now);

 RETURN jsonb_build_object('success',true,'idempotent',false,'transaction_id',v_tx_id,'settlement_id',v_settlement_id,'reference_number',v_reference,'amount',round(p_amount,2),'server_time',v_now);
END;$function$;

CREATE OR REPLACE FUNCTION public.request_owner_payout_settlement_atomic(p_owner_id uuid, p_amount numeric, p_method text DEFAULT 'instapay'::text, p_destination text DEFAULT ''::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
 v_owner record; v_pending_count int:=0; v_settlement_id uuid; v_summary jsonb;
 v_now timestamptz:=timezone('utc',now()); v_available_balance numeric:=0;
 v_method text; v_destination text;
begin
 IF auth.uid() IS DISTINCT FROM p_owner_id OR auth.uid() IS NULL THEN
  PERFORM public.require_active_admin_actor();
 END IF;
 if p_amount is null or p_amount::text in ('NaN','Infinity','-Infinity') or round(p_amount,2)<=0 then return jsonb_build_object('success',false,'error','يجب أن يكون مبلغ السحب أكبر من الصفر.'); end if;
 select * into v_owner from public.users where id=p_owner_id
  and role in ('owner','admin','co_founder','cofounder','super_admin') and not coalesce(is_blocked,false) for update;
 if not found then return jsonb_build_object('success',false,'error','حساب المالك غير موجود.'); end if;

 v_method:=lower(trim(coalesce(p_method,'')));
 v_method:=case v_method when 'wallet' then 'vodafone_cash' when 'vodafone' then 'vodafone_cash' when 'bank' then 'bank_transfer' else v_method end;
 if v_method not in ('instapay','vodafone_cash','bank_transfer') then return jsonb_build_object('success',false,'error','وسيلة السحب غير مدعومة.'); end if;

 v_destination:=case v_method
  when 'instapay' then trim(coalesce(v_owner.p2p_instapay,''))
  when 'vodafone_cash' then trim(coalesce(v_owner.p2p_vodafone,''))
  when 'bank_transfer' then trim(coalesce(v_owner.p2p_bank,''))
 end;
 if v_destination='' then return jsonb_build_object('success',false,'error','بيانات جهة التحويل لهذه الوسيلة غير مسجلة في حسابك.'); end if;
 if p_destination is not null and trim(p_destination)<>'' and trim(p_destination)<>v_destination then
  return jsonb_build_object('success',false,'error','بيانات جهة التحويل تغيرت عن البيانات المسجلة. حدّث إعدادات الحساب ثم أعد المحاولة.'); end if;

 select count(*) into v_pending_count from public.payout_settlements where owner_id=p_owner_id and status in ('pending','approved');
 if v_pending_count>0 then return jsonb_build_object('success',false,'error','لديك طلب سحب قيد المراجعة بالفعل.'); end if;

 v_summary:=public.get_owner_financial_summary(p_owner_id);
 IF coalesce((v_summary->>'success')::boolean,false) IS NOT TRUE THEN
  RETURN jsonb_build_object('success',false,'error','Owner financial summary unavailable');
 END IF;
 v_available_balance:=round(coalesce((v_summary->>'available_balance')::numeric,0),2);

 if round(p_amount,2)>round(v_available_balance,2) then
  return jsonb_build_object('success',false,'error','المبلغ المطلوب ('||round(p_amount,2)||' ج.م) يتجاوز رصيدك المتاح للسحب ('||round(v_available_balance,2)||' ج.م).','available_balance',round(v_available_balance,2));
 end if;

 insert into public.payout_settlements(owner_id,amount,method,destination,status,created_at,updated_at)
 values(p_owner_id,round(p_amount,2),v_method,v_destination,'pending',v_now,v_now) returning id into v_settlement_id;

 insert into public.transactions(user_id,amount,type,status,payment_method,metadata,created_at,updated_at)
 values(p_owner_id,round(p_amount,2),'payout_pending','pending',v_method,
 jsonb_build_object('settlement_id',v_settlement_id,'destination',v_destination,'owner_name',coalesce(v_owner.name,'Unknown Owner'),
 'owner_phone',coalesce(v_owner.phone,''),'remaining_balance_after',round(v_available_balance-p_amount,2)),v_now,v_now);

 insert into public.notifications(user_id,title,body,type,is_read,created_at)
 select id,'طلب سحب أرباح جديد','طلب المالك '||coalesce(v_owner.name,'مالك')||' سحب '||round(p_amount,2)||' ج.م عبر '||v_method,'payout',false,v_now
 from public.users where role in ('admin','co_founder','cofounder','super_admin');

 return jsonb_build_object('success',true,'settlement_id',v_settlement_id,'available_balance',round(v_available_balance-p_amount,2),
 'method',v_method,'destination',v_destination,'message','تم تقديم طلب سحب الأرباح بنجاح وجارٍ مراجعته من الإدارة.');
end;
$function$;

CREATE OR REPLACE FUNCTION public.approve_payout_settlement_atomic(p_settlement_id uuid, p_admin_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE 
  v_is_service_role boolean := (COALESCE(auth.jwt() ->> 'role', '') = 'service_role');
  v_caller_id       uuid := auth.uid();
  v_settlement      record; 
  v_now             timestamptz := timezone('utc', now()); 
  v_tx_id           uuid;
  v_summary         jsonb;
  v_available       numeric;
BEGIN
  -- Strict Admin Authorization Check
  IF NOT v_is_service_role THEN
    IF v_caller_id IS NULL THEN
      RETURN jsonb_build_object('success', false, 'error', 'AUTHENTICATION_REQUIRED');
    END IF;

    IF NOT public.is_admin_or_cofounder(v_caller_id) THEN
      RETURN jsonb_build_object('success', false, 'error', 'UNAUTHORIZED_ADMIN_REQUIRED');
    END IF;
  END IF;

  SELECT * INTO v_settlement FROM public.payout_settlements WHERE id = p_settlement_id FOR UPDATE;
  IF NOT FOUND THEN 
    RETURN jsonb_build_object('success', false, 'error', 'Settlement record not found'); 
  END IF;

  IF v_settlement.status = 'completed' THEN 
    RETURN jsonb_build_object('success', true, 'idempotent', true, 'settlement_id', p_settlement_id, 'amount', v_settlement.amount); 
  END IF;

  IF v_settlement.status NOT IN ('pending', 'approved') THEN 
    RETURN jsonb_build_object('success', false, 'error', 'Settlement is not payable in its current state'); 
  END IF;

  -- Owner balance lock serializes owner requests, manual records and approvals.
  PERFORM 1 FROM public.users WHERE id=v_settlement.owner_id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success',false,'error','Owner not found'); END IF;
  v_summary:=public.get_owner_financial_summary(v_settlement.owner_id);
  IF coalesce((v_summary->>'success')::boolean,false) IS NOT TRUE THEN
    RETURN jsonb_build_object('success',false,'error','Owner financial summary unavailable');
  END IF;
  v_available:=round(greatest(0,
    coalesce((v_summary->>'realized_online_revenue')::numeric,0)
    - coalesce((v_summary->>'total_withdrawn')::numeric,0)
    - greatest(0,coalesce((v_summary->>'pending_payouts')::numeric,0)-v_settlement.amount)),2);
  IF v_settlement.amount > v_available THEN
    RETURN jsonb_build_object('success',false,'error','Payout exceeds authoritative owner available balance',
      'available_balance',v_available,'requested_amount',v_settlement.amount);
  END IF;

  UPDATE public.payout_settlements 
  SET status = 'completed', 
      admin_notes = COALESCE(p_admin_notes, admin_notes), 
      updated_at = v_now 
  WHERE id = p_settlement_id;

  SELECT id INTO v_tx_id FROM public.transactions 
  WHERE type = 'payout_pending' AND status = 'pending' AND (metadata->>'settlement_id') = p_settlement_id::text 
  ORDER BY created_at DESC LIMIT 1 FOR UPDATE;

  IF v_tx_id IS NOT NULL THEN
    UPDATE public.transactions 
    SET type = 'payout_disbursed', 
        status = 'completed', 
        description = 'صرف أرباح مالك ملعب بعد اعتماد الإدارة',
        metadata = COALESCE(metadata, '{}'::jsonb) || jsonb_build_object('approved_by', v_caller_id, 'approved_at', v_now, 'admin_notes', p_admin_notes), 
        updated_at = v_now 
    WHERE id = v_tx_id;
  ELSE
    SELECT id INTO v_tx_id FROM public.transactions 
    WHERE type = 'payout_disbursed' AND status = 'completed' AND (metadata->>'settlement_id') = p_settlement_id::text 
    LIMIT 1;

    IF v_tx_id IS NULL THEN
      INSERT INTO public.transactions(user_id, amount, type, status, payment_method, reference_number, metadata, created_at, updated_at)
      VALUES(v_settlement.owner_id, v_settlement.amount, 'payout_disbursed', 'completed', v_settlement.method, 'SETTLEMENT_' || replace(p_settlement_id::text, '-', ''),
        jsonb_build_object('settlement_id', p_settlement_id, 'destination', v_settlement.destination, 'approved_by', v_caller_id, 'approved_at', v_now, 'admin_notes', p_admin_notes), v_now, v_now) 
      RETURNING id INTO v_tx_id;
    END IF;
  END IF;

  RETURN jsonb_build_object('success', true, 'settlement_id', p_settlement_id, 'transaction_id', v_tx_id, 'amount', v_settlement.amount);
END;$function$;

COMMIT;
