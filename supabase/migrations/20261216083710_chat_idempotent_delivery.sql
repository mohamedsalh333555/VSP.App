-- Idempotent receipts preserve canonical chat policy and unread bookkeeping.
CREATE TABLE IF NOT EXISTS public.vsp_chat_send_receipts (
  sender_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  request_id uuid NOT NULL,
  conversation_id uuid NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  content_digest bytea NOT NULL,
  message_id uuid NOT NULL,
  PRIMARY KEY (sender_id,request_id)
);

ALTER TABLE public.vsp_chat_send_receipts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.vsp_chat_send_receipts FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.send_chat_message_idempotent(
  p_conversation_id uuid,
  p_request_id uuid,
  p_text text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $receipt$
DECLARE
  v_sender uuid := auth.uid();
  v_text text := btrim(coalesce(p_text,''));
  v_digest bytea;
  v_receipt public.vsp_chat_send_receipts%ROWTYPE;
  v_result jsonb;
  v_id uuid;
BEGIN
  IF v_sender IS NULL OR coalesce(auth.role(),'') <> 'authenticated' THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_conversation_id IS NULL OR p_request_id IS NULL THEN
    RAISE EXCEPTION 'INVALID_MESSAGE_REQUEST';
  END IF;
  IF v_text = '' THEN RAISE EXCEPTION 'EMPTY_MESSAGE'; END IF;

  -- Serialize retries by signed-in actor and attempt, not by message text.
  PERFORM pg_advisory_xact_lock(hashtextextended(v_sender::text || ':' || p_request_id::text, 4251098));
  IF NOT EXISTS (
    SELECT 1 FROM public.conversations c
    WHERE c.id = p_conversation_id AND v_sender = ANY(c.participant_ids)
  ) THEN
    RAISE EXCEPTION 'CONVERSATION_ACCESS_DENIED';
  END IF;

  v_digest := sha256(convert_to(v_text, 'UTF8'));
  SELECT * INTO v_receipt
  FROM public.vsp_chat_send_receipts
  WHERE sender_id = v_sender AND request_id = p_request_id;
  IF FOUND THEN
    IF v_receipt.conversation_id <> p_conversation_id OR v_receipt.content_digest <> v_digest THEN
      RAISE EXCEPTION 'MESSAGE_REQUEST_MISMATCH';
    END IF;
    RETURN jsonb_build_object('success', true, 'message_id', v_receipt.message_id, 'replayed', true);
  END IF;

  -- Keep the original authorization, write window, unread count and fanout.
  v_result := public.send_chat_message_atomic(p_conversation_id, v_text);
  IF coalesce(v_result->>'success','false') <> 'true' THEN
    RETURN coalesce(v_result, jsonb_build_object('success',false,'error','MESSAGE_SEND_FAILED'));
  END IF;
  v_id := nullif(v_result->>'message_id','')::uuid;
  IF v_id IS NULL THEN RAISE EXCEPTION 'MESSAGE_NOT_CONFIRMED'; END IF;

  INSERT INTO public.vsp_chat_send_receipts
    (sender_id, request_id, conversation_id, content_digest, message_id)
  VALUES(v_sender, p_request_id, p_conversation_id, v_digest, v_id);
  RETURN jsonb_build_object('success', true, 'message_id', v_id, 'replayed', false);
END;
$receipt$;
REVOKE ALL ON FUNCTION public.send_chat_message_idempotent(uuid,uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.send_chat_message_idempotent(uuid,uuid,text) TO authenticated;
