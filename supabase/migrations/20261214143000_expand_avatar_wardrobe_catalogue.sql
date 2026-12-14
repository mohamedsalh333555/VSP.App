-- Expand only the two personal cosmetic categories. Existing preferences stay valid.
alter table public.player_avatar_configs
  add constraint player_avatar_config_v1_expanded check (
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
    and configuration ->> 'boots' in ('0','1','2','3')
    and jsonb_typeof(configuration -> 'accessory') = 'number'
    and configuration ->> 'accessory' in ('0','1','2','3')
  ) not valid;
alter table public.player_avatar_configs validate constraint player_avatar_config_v1_expanded;
alter table public.player_avatar_configs drop constraint player_avatar_config_v1;
alter table public.player_avatar_configs rename constraint player_avatar_config_v1_expanded to player_avatar_config_v1;

do $migration$
declare
  body text := pg_get_functiondef('public.enforce_avatar_match_wardrobe()'::regprocedure);
  anchor text := '  if required_count > 0 and (select count(*) from (';
  addition text := $addition$  if NEW.configuration->>'boots' = '3'
      and (old_config->>'boots') is distinct from '3' then
    required_count := greatest(required_count, 3);
  end if;
  if NEW.configuration->>'accessory' = '3'
      and (old_config->>'accessory') is distinct from '3' then
    required_count := greatest(required_count, 4);
  end if;
$addition$;
begin
  if length(body) - length(replace(body, anchor, '')) <> length(anchor) then
    raise exception 'Review avatar reward guard before expanding wardrobe';
  end if;
  execute replace(body, anchor, addition || anchor);
end;
$migration$;
