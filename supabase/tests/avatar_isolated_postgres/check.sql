begin;
insert into auth.users (id) values
  ('00000000-0000-4000-8000-000000000001'),
  ('00000000-0000-4000-8000-000000000002');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
do $$
declare base jsonb := '{"version":1,"body":0,"face":0,"hair":0,"skin":0,"jersey":0,"shorts":0,"socks":0,"boots":0,"accessory":0}';
begin
  insert into public.player_avatar_configs values (auth.uid(), base);
  insert into public.player_avatar_configs values (auth.uid(), base || '{"jersey":2}')
  on conflict (user_id) do update
    set user_id = excluded.user_id, configuration = excluded.configuration;
  if not exists (select 1 from public.player_avatar_configs where configuration ->> 'jersey' = '2') then
    raise exception 'Account cannot load its own saved avatar';
  end if;
  begin
    update public.player_avatar_configs set configuration = base || '{"body":"1"}';
    raise exception 'Invalid configuration was accepted';
  exception when check_violation then null;
  end;
end $$;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000002","role":"authenticated"}', true);
do $$
declare base jsonb := '{"version":1,"body":0,"face":0,"hair":0,"skin":0,"jersey":0,"shorts":0,"socks":0,"boots":0,"accessory":0}';
begin
  if exists (select 1 from public.player_avatar_configs) then
    raise exception 'Unowned avatars are visible';
  end if;
  update public.player_avatar_configs set configuration = base;
  if found then raise exception 'Unowned avatars are editable'; end if;
  insert into public.player_avatar_configs values (auth.uid(), base);
end $$;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000002","role":"authenticated","is_anonymous":true}', true);
do $$ begin
  if exists (select 1 from public.player_avatar_configs) then
    raise exception 'Anonymous session can see avatar choices';
  end if;
end $$;
reset role;
rollback;
