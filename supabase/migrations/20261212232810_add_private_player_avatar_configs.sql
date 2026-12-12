create table public.player_avatar_configs (
  user_id uuid primary key references auth.users (id) on delete cascade,
  configuration jsonb not null,
  constraint player_avatar_config_v1 check (
    jsonb_typeof(configuration) = 'object'
    and configuration ?& array['version', 'body', 'face', 'hair', 'skin', 'jersey', 'shorts', 'socks', 'boots', 'accessory']
    and configuration - array['version', 'body', 'face', 'hair', 'skin', 'jersey', 'shorts', 'socks', 'boots', 'accessory'] = '{}'::jsonb
    and jsonb_typeof(configuration -> 'version') = 'number'
    and configuration ->> 'version' = '1'
    and jsonb_typeof(configuration -> 'body') = 'number'
    and configuration ->> 'body' in ('0','1','2')
    and jsonb_typeof(configuration -> 'face') = 'number'
    and configuration ->> 'face' in ('0','1','2')
    and jsonb_typeof(configuration -> 'hair') = 'number'
    and configuration ->> 'hair' in ('0','1','2')
    and jsonb_typeof(configuration -> 'skin') = 'number'
    and configuration ->> 'skin' in ('0','1','2')
    and jsonb_typeof(configuration -> 'jersey') = 'number'
    and configuration ->> 'jersey' in ('0','1','2')
    and jsonb_typeof(configuration -> 'shorts') = 'number'
    and configuration ->> 'shorts' in ('0','1','2')
    and jsonb_typeof(configuration -> 'socks') = 'number'
    and configuration ->> 'socks' in ('0','1','2')
    and jsonb_typeof(configuration -> 'boots') = 'number'
    and configuration ->> 'boots' in ('0','1','2')
    and jsonb_typeof(configuration -> 'accessory') = 'number'
    and configuration ->> 'accessory' in ('0','1','2')
  )
);
alter table public.player_avatar_configs enable row level security;
revoke all on table public.player_avatar_configs from public, anon, authenticated, service_role;
grant select, insert, update on table public.player_avatar_configs to authenticated;
create policy player_avatar_select_own on public.player_avatar_configs
  for select to authenticated using (
    user_id = (select auth.uid())
    and coalesce((select auth.jwt()) ->> 'is_anonymous', 'false') <> 'true'
  );
create policy player_avatar_insert_own on public.player_avatar_configs
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and coalesce((select auth.jwt()) ->> 'is_anonymous', 'false') <> 'true'
  );
create policy player_avatar_update_own on public.player_avatar_configs
  for update to authenticated using (
    user_id = (select auth.uid())
    and coalesce((select auth.jwt()) ->> 'is_anonymous', 'false') <> 'true'
  ) with check (
    user_id = (select auth.uid())
    and coalesce((select auth.jwt()) ->> 'is_anonymous', 'false') <> 'true'
  );
