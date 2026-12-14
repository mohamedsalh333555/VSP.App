insert into public.teams values ('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000004'),('00000000-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000005');
insert into public.team_members
select a,b,now() + c from (values ('00000000-0000-0000-0000-000000000002'::uuid,'00000000-0000-0000-0000-000000000004'::uuid, interval '-2 days'),
('00000000-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000005', interval '-2 days'),('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000006', interval '-2 days'),
('00000000-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000007', interval '-2 days'),('00000000-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000008',interval '0')) as m(a,b,c);
insert into public.bookings
  (id,booking_type,status,is_paid,payment_status,end_time,player_team_id,opponent_team_id)
select v,'challenge','confirmed',true,'paid',now()-interval '1 day','00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000003' from
  (values ('00000000-0000-0000-0000-000000000001'::uuid), ('00000000-0000-0000-0000-000000000009')) i(v);
do $$
begin
  perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000004', true);
  if (public.submit_challenge_result_atomic('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002','homeWin')->>'finalized') is distinct from 'false'
     or exists (select from public.player_avatar_match_rewards) then
    raise exception 'First submission must not issue any reward';
  end if;
  perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000005', true);
  if (public.submit_challenge_result_atomic('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000003','draw')->>'state') is distinct from 'mismatch'
     or exists (select from public.player_avatar_match_rewards) then
    raise exception 'Mismatch must not issue any reward';
  end if;
  perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000004', true);
  if (public.submit_challenge_result_atomic('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002','draw')->>'finalized') is distinct from 'true' then
    raise exception 'Matching draw must finalize';
  end if;
  if (select count(*) from public.player_avatar_match_rewards where booking_id='00000000-0000-0000-0000-000000000001') <> 4
     or exists(select from public.player_avatar_match_rewards where user_id='00000000-0000-0000-0000-000000000008') then
    raise exception 'Include eligible members of both teams, without late joiners';
  end if;
  if (public.submit_challenge_result_atomic('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002','draw')->>'error') is distinct from 'RESULT_ALREADY_FINALIZED' then
    raise exception 'A confirmed result must not be reissued';
  end if;
  perform public.submit_challenge_result_atomic('00000000-0000-0000-0000-000000000009','00000000-0000-0000-0000-000000000002','homeWin');
  perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000005', true);
  perform public.submit_challenge_result_atomic('00000000-0000-0000-0000-000000000009','00000000-0000-0000-0000-000000000003','homeWin');
  if not exists(select from public.player_avatar_match_rewards where booking_id='00000000-0000-0000-0000-000000000009' and user_id='00000000-0000-0000-0000-000000000007') then
    raise exception 'Members of the losing team still receive cosmetics';
  end if;
  if has_table_privilege('authenticated','public.player_avatar_match_rewards','insert')
    or has_table_privilege('authenticated','public.player_avatar_match_rewards','update')
    or has_table_privilege('anon','public.player_avatar_match_rewards','select') then
    raise exception 'Unexpected access to reward receipts';
  end if;
end $$;
do $$
begin
  insert into public.player_avatar_configs values
    ('00000000-0000-0000-0000-000000000007','{"boots":2,"accessory":1}');
  begin
    insert into public.player_avatar_configs values
      ('00000000-0000-0000-0000-000000000008','{"boots":2}');
    raise exception 'Unrewarded account must not equip locked options';
  exception when check_violation then null;
  end;
end $$;
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000007',false);
do $$ begin
  if (select count(*) from public.player_avatar_match_rewards) <> 2
    or exists(select from public.player_avatar_match_rewards where user_id<>'00000000-0000-0000-0000-000000000007') then
    raise exception 'Only own rewards should be visible';
  end if;
end $$;
