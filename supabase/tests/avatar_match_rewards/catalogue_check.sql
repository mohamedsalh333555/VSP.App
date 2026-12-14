do $$
declare
  candidate uuid := '00000000-0000-0000-0000-000000000007';
  snapshot jsonb := '{"version":1,"body":0,"face":0,"hair":0,"skin":0,"jersey":0,"shorts":0,"socks":0,"boots":3,"accessory":0}';
begin
  begin
    insert into public.player_avatar_configs values(candidate,snapshot);
    raise exception 'Sprint boot must not be available at the second match';
  exception when check_violation then null;
  end;

  insert into public.bookings(id) values
    ('00000000-0000-0000-0000-000000000010'),('00000000-0000-0000-0000-000000000011');
  insert into public.player_avatar_match_rewards(booking_id,user_id)
    values('00000000-0000-0000-0000-000000000010',candidate);
  insert into public.player_avatar_configs values(candidate,snapshot);
  begin
    update public.player_avatar_configs set configuration=jsonb_set(configuration,'{accessory}','3');
    raise exception 'Match Set must not be available at the third match';
  exception when check_violation then null;
  end;
  insert into public.player_avatar_match_rewards(booking_id,user_id)
    values('00000000-0000-0000-0000-000000000011',candidate);
  update public.player_avatar_configs set configuration=jsonb_set(configuration,'{accessory}','3');
  if not exists(select from public.player_avatar_configs where user_id=candidate
      and configuration->>'boots'='3' and configuration->>'accessory'='3') then
    raise exception 'Earned new cosmetics did not persist';
  end if;
end $$;
