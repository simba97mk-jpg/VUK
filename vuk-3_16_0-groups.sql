-- VUK 3.16.0: group replies, reactions, message moderation, polls, and permissions.
-- Existing group data remains intact. Timer is OFF by default and applies to new messages only.
alter table vuk_priv_private.groups_311
 add column if not exists timer_seconds_316 integer not null default 0 check(timer_seconds_316 in(0,300,3600,86400,604800)),
 add column if not exists send_mode_316 text not null default 'all' check(send_mode_316 in('all','staff')),
 add column if not exists media_allowed_316 boolean not null default true,
 add column if not exists polls_allowed_316 boolean not null default true;
alter table vuk_priv_private.group_members_311 drop constraint group_members_311_role_check;
alter table vuk_priv_private.group_members_311 add constraint group_members_311_role_check check(role in('owner','admin','moderator','member'));
alter table vuk_priv_private.group_messages_311
 add column if not exists reply_id_316 uuid,
 add column if not exists edited_at_316 timestamptz,
 add column if not exists deleted_at_316 timestamptz,
 add column if not exists expires_at_316 timestamptz,
 add column if not exists poll_options_316 jsonb,
 add column if not exists poll_closed_at_316 timestamptz;
create index if not exists group_expiry_316 on vuk_priv_private.group_messages_311(expires_at_316) where expires_at_316 is not null;
create table if not exists vuk_priv_private.group_reactions_316(
 message_id uuid not null references vuk_priv_private.group_messages_311(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 emoji text not null check(emoji in('❤️','🔥','😂','👍','😮','😢')),
 primary key(message_id,user_id)
);
create table if not exists vuk_priv_private.group_votes_316(
 message_id uuid not null references vuk_priv_private.group_messages_311(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 choice integer not null check(choice between 0 and 5),
 primary key(message_id,user_id)
);
alter table vuk_priv_private.group_reactions_316 enable row level security;
alter table vuk_priv_private.group_votes_316 enable row level security;
revoke all on vuk_priv_private.group_reactions_316,vuk_priv_private.group_votes_316 from public,anon,authenticated;
-- Existing clients also receive protected, current content. A reply is a live pointer,
-- not a stored copy of the original text; expired/deleted targets expose no preview.
create or replace function vuk_priv_private.group_message_json_311(p_id uuid) returns jsonb
language sql stable security definer set search_path='' as $$
 select jsonb_build_object(
 'id',m.id,'group_id',m.group_id,'handle',coalesce(u.handle,'deleted'),'name',coalesce(u.name,u.handle,'Видалений акаунт'),
 'text',m.text,'media',m.media,'created_at',m.created_at,
 'edited_at_316',m.edited_at_316,'deleted_at_316',m.deleted_at_316,'expires_at_316',m.expires_at_316,
 'reply',case when m.reply_id_316 is null then null else coalesce((
  select jsonb_build_object('id',t.id,'name',coalesce(tu.name,tu.handle,'Видалений акаунт'),
   'text',case when t.expires_at_316 is not null then 'Зникаюче повідомлення' when t.poll_options_316 is not null then 'Опитування' else left(coalesce(nullif(t.text,''),t.media->>'filename','Вкладення'),160) end,
   'expires_at_316',t.expires_at_316)
  from vuk_priv_private.group_messages_311 t left join public.vuk_users tu on tu.auth_user_id=t.sender_id
  where t.id=m.reply_id_316 and t.group_id=m.group_id and t.deleted_at_316 is null and (t.expires_at_316 is null or t.expires_at_316>now())
 ),jsonb_build_object('id',m.reply_id_316,'unavailable',true)) end,
 'reactions',coalesce((select jsonb_agg(jsonb_build_object('emoji',r.emoji,'count',r.n,'mine',r.mine) order by r.emoji)
  from (select emoji,count(*) n,bool_or(user_id=auth.uid()) mine from vuk_priv_private.group_reactions_316 where message_id=m.id group by emoji) r),'[]'::jsonb),
 'poll',case when m.poll_options_316 is not null then jsonb_build_object(
  'options',m.poll_options_316,'closed',m.poll_closed_at_316 is not null,
  'my_vote',(select choice from vuk_priv_private.group_votes_316 where message_id=m.id and user_id=auth.uid()),
  'total',(select count(*) from vuk_priv_private.group_votes_316 where message_id=m.id),
  'counts',(select jsonb_agg((select count(*) from vuk_priv_private.group_votes_316 v where v.message_id=m.id and v.choice=i) order by i) from generate_series(0,jsonb_array_length(m.poll_options_316)-1) i)
 ) else null end)
 from vuk_priv_private.group_messages_311 m left join public.vuk_users u on u.auth_user_id=m.sender_id
 where m.id=p_id and (m.expires_at_316 is null or m.expires_at_316>now())
 and auth.uid() is not null and vuk_priv_private.group_role_311(m.group_id,auth.uid()) is not null
$$;
create or replace function vuk_priv_private.group_send_316(p_group uuid,p_id uuid,p_text text,p_media jsonb,p_reply uuid,p_poll jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();g record;r text;m jsonb;txt text:=btrim(coalesce(p_text,''));old record;opts jsonb;n integer;stamp timestamptz;
begin
 select * into g from vuk_priv_private.groups_311 where id=p_group for share;
 if not found then raise exception 'VUK_GROUP_ACCESS';end if;
 r:=vuk_priv_private.group_require_311(p_group,a);
 if p_id is null or length(txt)>4000 then raise exception 'VUK_GROUP_FORMAT';end if;
 select group_id,sender_id into old from vuk_priv_private.group_messages_311 where id=p_id;
 if found then
  if old.group_id=p_group and old.sender_id=a then return vuk_priv_private.group_message_json_311(p_id);else raise exception 'VUK_GROUP_FORMAT';end if;
 end if;
 if r='member' and g.send_mode_316='staff' then raise exception 'VUK_GROUP_SEND_LOCKED';end if;
 if (select count(*) from vuk_priv_private.group_messages_311 where sender_id=a and created_at>now()-interval '1 minute')>=60 then raise exception 'VUK_GROUP_LIMIT';end if;
 if p_reply is not null and not exists(select 1 from vuk_priv_private.group_messages_311 where id=p_reply and group_id=p_group and deleted_at_316 is null and (expires_at_316 is null or expires_at_316>now())) then raise exception 'VUK_GROUP_REPLY';end if;
 if p_media is not null and p_media<>'null'::jsonb and r='member' and not g.media_allowed_316 then raise exception 'VUK_GROUP_MEDIA_LOCKED';end if;
 m:=vuk_priv_private.group_media_311(p_group,a,p_media);
 if p_poll is not null and p_poll<>'null'::jsonb then
  if r='member' and not g.polls_allowed_316 then raise exception 'VUK_GROUP_POLL_LOCKED';end if;
  if m is not null or txt='' or length(txt)>200 or jsonb_typeof(p_poll)<>'array' then raise exception 'VUK_GROUP_POLL';end if;
  n:=jsonb_array_length(p_poll);
  if n not between 2 and 6 or exists(select 1 from jsonb_array_elements(p_poll) v where jsonb_typeof(v)<>'string' or length(btrim(v#>>'{}')) not between 1 and 80) then raise exception 'VUK_GROUP_POLL';end if;
  if (select count(distinct lower(btrim(v#>>'{}'))) from jsonb_array_elements(p_poll) v)<>n then raise exception 'VUK_GROUP_POLL';end if;
  select jsonb_agg(btrim(v#>>'{}') order by ord) into opts from jsonb_array_elements(p_poll) with ordinality z(v,ord);
 end if;
 if txt='' and m is null then raise exception 'VUK_GROUP_FORMAT';end if;
 stamp:=clock_timestamp();
 insert into vuk_priv_private.group_messages_311(id,group_id,sender_id,text,media,created_at,reply_id_316,expires_at_316,poll_options_316)
 values(p_id,p_group,a,txt,m,stamp,p_reply,case when g.timer_seconds_316>0 then stamp+make_interval(secs=>g.timer_seconds_316) else null end,opts);
 return vuk_priv_private.group_message_json_311(p_id);
end $$;
-- Preserve compatibility with already installed 3.11–3.15 clients, including permission checks.
create or replace function vuk_priv_private.group_send_311(p_group uuid,p_id uuid,p_text text,p_media jsonb default null) returns jsonb
language sql security definer set search_path='' as $$select vuk_priv_private.group_send_316(p_group,p_id,p_text,p_media,null,null)$$;
create or replace function vuk_priv_private.group_action_316(p_group uuid,p_id uuid,p_action text,p_value jsonb default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();r text;targetrole text;m record;v text:=p_value#>>'{}';choice integer;canmoderate boolean;
begin
 perform 1 from vuk_priv_private.groups_311 where id=p_group for update;
 if not found then raise exception 'VUK_GROUP_ACCESS';end if;
 r:=vuk_priv_private.group_require_311(p_group,a);
 select * into m from vuk_priv_private.group_messages_311 where id=p_id and group_id=p_group for update;
 if not found or m.deleted_at_316 is not null or (m.expires_at_316 is not null and m.expires_at_316<=clock_timestamp()) then raise exception 'VUK_GROUP_MESSAGE';end if;
 targetrole:=coalesce(vuk_priv_private.group_role_311(p_group,m.sender_id),'member');
 canmoderate:=(m.sender_id=a or r='owner' or (r='admin' and targetrole in('member','moderator')) or (r='moderator' and targetrole='member'));
 if p_action='react' then
  if v is null or v not in('','❤️','🔥','😂','👍','😮','😢') then raise exception 'VUK_GROUP_FORMAT';end if;
  if v='' then delete from vuk_priv_private.group_reactions_316 where message_id=p_id and user_id=a;
  else insert into vuk_priv_private.group_reactions_316(message_id,user_id,emoji) values(p_id,a,v) on conflict(message_id,user_id) do update set emoji=excluded.emoji;end if;
 elsif p_action='edit' then
  if m.sender_id<>a or m.media is not null or m.poll_options_316 is not null then raise exception 'VUK_GROUP_ROLE';end if;
  if v is null or length(btrim(v)) not between 1 and 4000 then raise exception 'VUK_GROUP_FORMAT';end if;
  update vuk_priv_private.group_messages_311 set text=btrim(v),edited_at_316=clock_timestamp() where id=p_id;
 elsif p_action='delete' then
  if not canmoderate then raise exception 'VUK_GROUP_ROLE';end if;
  update vuk_priv_private.group_messages_311 set text='Повідомлення видалено',media=null,poll_options_316=null,poll_closed_at_316=null,reply_id_316=null,edited_at_316=null,deleted_at_316=clock_timestamp() where id=p_id;
  delete from vuk_priv_private.group_votes_316 where message_id=p_id;
  delete from vuk_priv_private.group_reactions_316 where message_id=p_id;
  update vuk_priv_private.groups_311 set pinned_id=null where id=p_group and pinned_id=p_id;
 elsif p_action='vote' then
  if m.poll_options_316 is null or m.poll_closed_at_316 is not null or v is null or v !~ '^[0-5]$' then raise exception 'VUK_GROUP_POLL';end if;
  choice:=v::integer;
  if choice>=jsonb_array_length(m.poll_options_316) then raise exception 'VUK_GROUP_POLL';end if;
  insert into vuk_priv_private.group_votes_316(message_id,user_id,choice) values(p_id,a,choice) on conflict(message_id,user_id) do update set choice=excluded.choice;
 elsif p_action='unvote' then
  if m.poll_options_316 is null or m.poll_closed_at_316 is not null then raise exception 'VUK_GROUP_POLL';end if;
  delete from vuk_priv_private.group_votes_316 where message_id=p_id and user_id=a;
 elsif p_action='close_poll' then
  if m.poll_options_316 is null or m.poll_closed_at_316 is not null then raise exception 'VUK_GROUP_POLL';end if;
  if m.sender_id<>a and r not in('owner','admin') then raise exception 'VUK_GROUP_ROLE';end if;
  update vuk_priv_private.group_messages_311 set poll_closed_at_316=clock_timestamp() where id=p_id;
 else raise exception 'VUK_GROUP_FORMAT';end if;
 return vuk_priv_private.group_message_json_311(p_id);
end $$;
-- Bounded refresh for old loaded messages, reactions, vote totals and reply targets.
-- Return only messages from the current group; absence means expired/unavailable.
create or replace function vuk_priv_private.group_sync_316(p_group uuid,p_ids uuid[]) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();
begin
 perform vuk_priv_private.group_require_311(p_group,a);
 if coalesce(cardinality(p_ids),0)>120 then raise exception 'VUK_GROUP_LIMIT';end if;
 return coalesce((select jsonb_agg(vuk_priv_private.group_message_json_311(m.id)) from vuk_priv_private.group_messages_311 m
 where m.group_id=p_group and m.id=any(p_ids) and (m.expires_at_316 is null or m.expires_at_316>now())),'[]'::jsonb);
end $$;
create or replace function vuk_priv_private.group_expiry_cleanup_316() returns integer
language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 delete from vuk_priv_private.group_messages_311 where id in(select id from vuk_priv_private.group_messages_311 where expires_at_316<=clock_timestamp() order by expires_at_316 limit 5000 for update skip locked);
 get diagnostics n=row_count;return n;
end $$;
create or replace function public.vuk_group_send_316(p_group uuid,p_id uuid,p_text text,p_media jsonb default null,p_reply uuid default null,p_poll jsonb default null) returns jsonb
language sql security invoker set search_path='' as $$select vuk_priv_private.group_send_316(p_group,p_id,p_text,p_media,p_reply,p_poll)$$;
create or replace function public.vuk_group_action_316(p_group uuid,p_id uuid,p_action text,p_value jsonb default null) returns jsonb
language sql security invoker set search_path='' as $$select vuk_priv_private.group_action_316(p_group,p_id,p_action,p_value)$$;
create or replace function public.vuk_group_sync_316(p_group uuid,p_ids uuid[]) returns jsonb
language sql stable security invoker set search_path='' as $$select vuk_priv_private.group_sync_316(p_group,p_ids)$$;
revoke all on function vuk_priv_private.group_send_316(uuid,uuid,text,jsonb,uuid,jsonb),vuk_priv_private.group_action_316(uuid,uuid,text,jsonb),vuk_priv_private.group_sync_316(uuid,uuid[]),vuk_priv_private.group_expiry_cleanup_316(),public.vuk_group_send_316(uuid,uuid,text,jsonb,uuid,jsonb),public.vuk_group_action_316(uuid,uuid,text,jsonb),public.vuk_group_sync_316(uuid,uuid[]) from public,anon,authenticated;
grant execute on function vuk_priv_private.group_send_316(uuid,uuid,text,jsonb,uuid,jsonb),vuk_priv_private.group_action_316(uuid,uuid,text,jsonb),vuk_priv_private.group_sync_316(uuid,uuid[]),public.vuk_group_send_316(uuid,uuid,text,jsonb,uuid,jsonb),public.vuk_group_action_316(uuid,uuid,text,jsonb),public.vuk_group_sync_316(uuid,uuid[]) to authenticated;
select cron.schedule('vuk-group-expiry-316','* * * * *','select vuk_priv_private.group_expiry_cleanup_316();');

create or replace function vuk_priv_private.group_list_311() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); h text:=lower(vuk_priv_private.actor_handle()); gs jsonb; inv jsonb;
begin
 select coalesce(jsonb_agg(item order by activity desc),'[]'::jsonb) into gs from (
 select vuk_priv_private.group_card_311(g.id,a)||jsonb_build_object(
 'last',case when l.id is null then null else vuk_priv_private.group_message_json_311(l.id) end,
 'unread',(select least(count(*),999) from vuk_priv_private.group_messages_311 z where z.group_id=g.id and (z.expires_at_316 is null or z.expires_at_316>now()) and z.deleted_at_316 is null and z.sender_id<>a and z.created_at>m.last_read_at),
 'mention',exists(select 1 from vuk_priv_private.group_messages_311 z where z.group_id=g.id and (z.expires_at_316 is null or z.expires_at_316>now()) and z.deleted_at_316 is null and z.sender_id<>a and z.created_at>m.last_read_at and h in(select * from vuk_priv_private.comm_mentions_392(z.text)))) item,
 coalesce(l.created_at,g.created_at) activity
 from vuk_priv_private.group_members_311 m join vuk_priv_private.groups_311 g on g.id=m.group_id
 left join lateral(select z.id,z.created_at from vuk_priv_private.group_messages_311 z where z.group_id=g.id and (z.expires_at_316 is null or z.expires_at_316>now()) and z.deleted_at_316 is null order by z.created_at desc,z.id desc limit 1) l on true
 where m.user_id=a) q;
 select coalesce(jsonb_agg(vuk_priv_private.group_card_311(i.group_id,a)||jsonb_build_object('invited_by',coalesce(u.handle,'')) order by i.created_at desc),'[]'::jsonb) into inv
 from vuk_priv_private.group_invites_311 i left join public.vuk_users u on u.auth_user_id=i.invited_by where i.target_id=a;
 return jsonb_build_object('groups',gs,'invites',inv);
end $$;

create or replace function vuk_priv_private.group_detail_311(p_group uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); r text; g record; people jsonb; invites jsonb; bans jsonb; pin jsonb;
begin
 r:=vuk_priv_private.group_require_311(p_group,a);
 select * into g from vuk_priv_private.groups_311 where id=p_group;
 select coalesce(jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name,'role',m.role,'me',m.user_id=a) order by case m.role when 'owner' then 0 when 'admin' then 1 when 'moderator' then 2 else 3 end,lower(u.name)),'[]'::jsonb) into people
 from vuk_priv_private.group_members_311 m join public.vuk_users u on u.auth_user_id=m.user_id where m.group_id=p_group;
 if r in('owner','admin') then
  select coalesce(jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name) order by i.created_at),'[]'::jsonb) into invites from vuk_priv_private.group_invites_311 i join public.vuk_users u on u.auth_user_id=i.target_id where i.group_id=p_group;
  select coalesce(jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name)),'[]'::jsonb) into bans from vuk_priv_private.group_bans_311 b join public.vuk_users u on u.auth_user_id=b.user_id where b.group_id=p_group;
 end if;
 if g.pinned_id is not null and exists(select 1 from vuk_priv_private.group_messages_311 m where m.id=g.pinned_id and m.group_id=p_group and m.deleted_at_316 is null and m.expires_at_316 is null) then pin:=vuk_priv_private.group_message_json_311(g.pinned_id);end if;
 return vuk_priv_private.group_card_311(p_group,a)||jsonb_build_object('timer_seconds_316',g.timer_seconds_316,'send_mode_316',g.send_mode_316,'media_allowed_316',g.media_allowed_316,'polls_allowed_316',g.polls_allowed_316,'members',people,'invites',coalesce(invites,'[]'::jsonb),'bans',coalesce(bans,'[]'::jsonb),'pin',pin,'token',case when r in('owner','admin') then g.invite_token else null end);
end $$;

create or replace function vuk_priv_private.group_messages_read_311(p_group uuid,p_mode text default 'all',p_query text default '',p_before timestamptz default null,p_before_id uuid default null,p_limit integer default 40) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();q text:=left(lower(btrim(coalesce(p_query,''))),200);
begin
 perform vuk_priv_private.group_require_311(p_group,a);
 return coalesce((select jsonb_agg(vuk_priv_private.group_message_json_311(x.id) order by x.created_at desc,x.id desc) from (
  select m.id,m.created_at from vuk_priv_private.group_messages_311 m where m.group_id=p_group and (m.expires_at_316 is null or m.expires_at_316>now())
  and (p_mode='all' or m.deleted_at_316 is null)
  and (p_before is null or (m.created_at,m.id)<(p_before,coalesce(p_before_id,'00000000-0000-0000-0000-000000000000'::uuid)))
  and case p_mode when 'all' then true when 'search' then q<>'' and strpos(lower(m.text||' '||coalesce(m.media->>'filename','')),q)>0
   when 'photos' then m.media->>'mediaType'='photo' when 'videos' then m.media->>'mediaType'='video'
   when 'files' then m.media->>'mediaType'='file' when 'voice' then m.media->>'mediaType'='voice' when 'links' then m.text~*'https?://'
   else false end
  order by m.created_at desc,m.id desc limit greatest(1,least(coalesce(p_limit,40),60))) x),'[]'::jsonb);
end $$;

create or replace function vuk_priv_private.group_media_read_311(object_path text,object_owner text) returns boolean language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();g uuid;
begin
 if a is null or vuk_priv_private.actor_handle() is null or object_owner is null or object_path is null or object_path !~ '^groupfiles/[0-9a-f-]{36}/[0-9a-f-]{36}/[a-zA-Z0-9_-]+\.[a-zA-Z0-9]{1,8}$' then return false;end if;
 if split_part(object_path,'/',3)<>object_owner then return false;end if;
 begin g:=split_part(object_path,'/',2)::uuid;exception when invalid_text_representation then return false;end;
 if vuk_priv_private.group_role_311(g,a) is null then return false;end if;
 return exists(select 1 from vuk_priv_private.groups_311 x where x.id=g and x.avatar_owner::text=object_owner and vuk_priv_private.media_single_391(x.avatar,object_path))
 or exists(select 1 from vuk_priv_private.group_messages_311 m where m.group_id=g and m.deleted_at_316 is null and (m.expires_at_316 is null or m.expires_at_316>now()) and m.sender_id::text=object_owner and vuk_priv_private.media_single_391(m.media->>'url',object_path));
end $$;

create or replace function vuk_priv_private.group_manage_311(p_group uuid,p_action text,p_target text default null,p_value jsonb default null) returns boolean language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();r text;b uuid;t text;g record;nm text;ds text;vis text;payload jsonb;message uuid;
begin
 select * into g from vuk_priv_private.groups_311 where id=p_group for update;
 if not found then raise exception 'VUK_GROUP_ACCESS';end if;
 r:=vuk_priv_private.group_require_311(p_group,a);
 if p_action='mute' or p_action='unmute' then update vuk_priv_private.group_members_311 set muted=(p_action='mute') where group_id=p_group and user_id=a;return true;end if;
 if p_action='leave' then
  if r='owner' then raise exception 'VUK_GROUP_OWNER';end if;
  delete from vuk_priv_private.group_members_311 where group_id=p_group and user_id=a;return true;
 end if;
 perform vuk_priv_private.assert_actor();
 if r not in('owner','admin') and not (r='moderator' and p_action in('pin','unpin')) then raise exception 'VUK_GROUP_ROLE';end if;
 if p_action='permissions' then
  if p_value is null or coalesce(p_value->>'timer','') not in('0','300','3600','86400','604800') or coalesce(p_value->>'send_mode','') not in('all','staff') or coalesce(jsonb_typeof(p_value->'media'),'')<>'boolean' or coalesce(jsonb_typeof(p_value->'polls'),'')<>'boolean' then raise exception 'VUK_GROUP_FORMAT';end if;
  update vuk_priv_private.groups_311 set timer_seconds_316=(p_value->>'timer')::integer,send_mode_316=p_value->>'send_mode',media_allowed_316=(p_value->>'media')::boolean,polls_allowed_316=(p_value->>'polls')::boolean where id=p_group;
 elsif p_action='edit' then
  nm:=btrim(p_value->>'name');ds:=btrim(coalesce(p_value->>'description',''));vis:=p_value->>'visibility';
  if nm is null or length(nm) not between 1 and 60 or length(ds)>500 or vis is null or vis not in('private','open') then raise exception 'VUK_GROUP_FORMAT';end if;
  if r<>'owner' and vis<>g.visibility then raise exception 'VUK_GROUP_ROLE';end if;
  update vuk_priv_private.groups_311 set name=nm,description=ds,visibility=vis where id=p_group;
 elsif p_action='avatar' then
  payload:=vuk_priv_private.group_media_311(p_group,a,p_value);
  if payload is null or payload->>'mediaType'<>'photo' or (payload->>'size')::bigint>5242880 then raise exception 'VUK_GROUP_MEDIA';end if;
  update vuk_priv_private.groups_311 set avatar=payload->>'url',avatar_owner=a where id=p_group;
 elsif p_action='avatar_remove' then update vuk_priv_private.groups_311 set avatar=null,avatar_owner=null where id=p_group;
 elsif p_action='link_rotate' then
  update vuk_priv_private.groups_311 set invite_token=replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-','') where id=p_group;
 elsif p_action='link_revoke' then update vuk_priv_private.groups_311 set invite_token=null where id=p_group;
 elsif p_action='pin' then
  select id into message from vuk_priv_private.group_messages_311 where group_id=p_group and id::text=p_target and deleted_at_316 is null and expires_at_316 is null;
  if message is null then raise exception 'VUK_GROUP_FORMAT';end if;
  update vuk_priv_private.groups_311 set pinned_id=message where id=p_group;
 elsif p_action='unpin' then update vuk_priv_private.groups_311 set pinned_id=null where id=p_group;
 elsif p_action in('invite','cancel_invite','kick','promote','moderate','demote','transfer','unban') then
  b:=vuk_priv_private.id_for(p_target);
  if b is null or b=a then raise exception 'VUK_PRIV_TARGET';end if;
  t:=vuk_priv_private.group_role_311(p_group,b);
  if p_action='invite' then
   if t is not null or exists(select 1 from vuk_priv_private.group_bans_311 where group_id=p_group and user_id=b) or not vuk_priv_private.permitted(p_target,'message') then raise exception 'VUK_GROUP_INVITE';end if;
   if (select count(*) from vuk_priv_private.group_invites_311 where group_id=p_group)>=100 then raise exception 'VUK_GROUP_LIMIT';end if;
   insert into vuk_priv_private.group_invites_311(group_id,target_id,invited_by) values(p_group,b,a) on conflict do nothing;
  elsif p_action='cancel_invite' then delete from vuk_priv_private.group_invites_311 where group_id=p_group and target_id=b;
  elsif p_action='unban' then delete from vuk_priv_private.group_bans_311 where group_id=p_group and user_id=b;
  elsif p_action='kick' then
   if t is null or t='owner' or (r='admin' and t<>'member') then raise exception 'VUK_GROUP_ROLE';end if;
   delete from vuk_priv_private.group_members_311 where group_id=p_group and user_id=b;
   delete from vuk_priv_private.group_invites_311 where group_id=p_group and target_id=b;
   insert into vuk_priv_private.group_bans_311(group_id,user_id) values(p_group,b) on conflict do nothing;
  else
   if r<>'owner' or t is null or t='owner' then raise exception 'VUK_GROUP_ROLE';end if;
   if p_action='promote' then update vuk_priv_private.group_members_311 set role='admin' where group_id=p_group and user_id=b;
   elsif p_action='moderate' then update vuk_priv_private.group_members_311 set role='moderator' where group_id=p_group and user_id=b;
   elsif p_action='demote' then update vuk_priv_private.group_members_311 set role='member' where group_id=p_group and user_id=b;
   else
    update vuk_priv_private.group_members_311 set role='admin' where group_id=p_group and user_id=a;
    update vuk_priv_private.group_members_311 set role='owner' where group_id=p_group and user_id=b;
    update vuk_priv_private.groups_311 set owner_id=b where id=p_group;
   end if;
  end if;
 else raise exception 'VUK_GROUP_FORMAT';end if;
 return true;
end $$;
