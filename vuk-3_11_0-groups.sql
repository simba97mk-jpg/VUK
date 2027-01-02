-- VUK 3.11.0 — private group chat storage, membership, invitations and role checks.
create table if not exists vuk_priv_private.groups_311 (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 name text not null check(length(btrim(name)) between 1 and 60),
 description text not null default '' check(length(description)<=500),
 visibility text not null default 'private' check(visibility in ('private','open')),
 avatar text, avatar_owner uuid references auth.users(id) on delete set null,
 invite_token text unique, pinned_id uuid,
 created_at timestamptz not null default now()
);
create table if not exists vuk_priv_private.group_members_311 (
 group_id uuid not null references vuk_priv_private.groups_311(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role text not null default 'member' check(role in('owner','admin','member')),
 muted boolean not null default false,joined_at timestamptz not null default now(),
 last_read_at timestamptz not null default now(),
 primary key(group_id,user_id)
);
create unique index if not exists group_one_owner_311 on vuk_priv_private.group_members_311(group_id) where role='owner';
create index if not exists group_member_user_311 on vuk_priv_private.group_members_311(user_id,group_id);
create table if not exists vuk_priv_private.group_invites_311(
 group_id uuid not null references vuk_priv_private.groups_311(id) on delete cascade,
 target_id uuid not null references auth.users(id) on delete cascade,
 invited_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(),
 primary key(group_id,target_id)
);
create index if not exists group_invite_target_311 on vuk_priv_private.group_invites_311(target_id);
create table if not exists vuk_priv_private.group_bans_311(
 group_id uuid not null references vuk_priv_private.groups_311(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 primary key(group_id,user_id)
);
create table if not exists vuk_priv_private.group_messages_311(
 id uuid primary key,group_id uuid not null references vuk_priv_private.groups_311(id) on delete cascade,
 sender_id uuid not null references auth.users(id) on delete cascade,
 text text not null check(length(text)<=4000),
 media jsonb,
 created_at timestamptz not null default clock_timestamp()
);
create index if not exists group_message_history_311 on vuk_priv_private.group_messages_311(group_id,created_at desc,id desc);
create index if not exists group_message_rate_311 on vuk_priv_private.group_messages_311(sender_id,created_at desc);
alter table vuk_priv_private.groups_311 enable row level security;
alter table vuk_priv_private.group_members_311 enable row level security;
alter table vuk_priv_private.group_invites_311 enable row level security;
alter table vuk_priv_private.group_bans_311 enable row level security;
alter table vuk_priv_private.group_messages_311 enable row level security;
revoke all on vuk_priv_private.groups_311,vuk_priv_private.group_members_311,vuk_priv_private.group_invites_311,vuk_priv_private.group_bans_311,vuk_priv_private.group_messages_311 from public,anon,authenticated;
-- No direct data API access; all read/write entrypoints validate auth and membership.
create or replace function vuk_priv_private.group_actor_311() returns uuid language plpgsql stable security definer set search_path='' as $$
begin if auth.uid() is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;return auth.uid();end $$;
create or replace function vuk_priv_private.group_role_311(g uuid,a uuid) returns text language sql stable security definer set search_path='' as $$
 select role from vuk_priv_private.group_members_311 where group_id=g and user_id=a
$$;
create or replace function vuk_priv_private.group_require_311(g uuid,a uuid) returns text language plpgsql stable security definer set search_path='' as $$
declare r text;
begin r:=vuk_priv_private.group_role_311(g,a);if r is null then raise exception 'VUK_GROUP_ACCESS';end if;return r;end $$;
create or replace function vuk_priv_private.group_card_311(g uuid,a uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('id',x.id,'name',x.name,'description',x.description,'visibility',x.visibility,
 'avatar',case when m.user_id is not null then x.avatar else null end,'role',m.role,'muted',coalesce(m.muted,false),
 'count',(select count(*) from vuk_priv_private.group_members_311 n where n.group_id=g))
 from vuk_priv_private.groups_311 x left join vuk_priv_private.group_members_311 m on m.group_id=x.id and m.user_id=a where x.id=g
$$;
create or replace function vuk_priv_private.group_message_json_311(p_id uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('id',m.id,'group_id',m.group_id,'handle',coalesce(u.handle,'deleted'),'name',coalesce(u.name,u.handle,'Видалений акаунт'),'text',m.text,'media',m.media,'created_at',m.created_at)
 from vuk_priv_private.group_messages_311 m left join public.vuk_users u on u.auth_user_id=m.sender_id where m.id=p_id
$$;
create or replace function vuk_priv_private.group_create_311(p_name text,p_description text,p_visibility text) returns uuid language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); g uuid;
begin
 if p_name is null or length(btrim(p_name)) not between 1 and 60 or length(coalesce(p_description,''))>500 or p_visibility is null or p_visibility not in('private','open') then raise exception 'VUK_GROUP_FORMAT';end if;
 if (select count(*) from vuk_priv_private.group_members_311 where user_id=a)>=100 then raise exception 'VUK_GROUP_LIMIT';end if;
 insert into vuk_priv_private.groups_311(owner_id,name,description,visibility) values(a,btrim(p_name),coalesce(btrim(p_description),''),p_visibility) returning id into g;
 insert into vuk_priv_private.group_members_311(group_id,user_id,role) values(g,a,'owner');return g;
end $$;
create or replace function vuk_priv_private.group_list_311() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); h text:=lower(vuk_priv_private.actor_handle()); gs jsonb; inv jsonb;
begin
 select coalesce(jsonb_agg(item order by activity desc),'[]'::jsonb) into gs from (
 select vuk_priv_private.group_card_311(g.id,a)||jsonb_build_object(
 'last',case when l.id is null then null else vuk_priv_private.group_message_json_311(l.id) end,
 'unread',(select least(count(*),999) from vuk_priv_private.group_messages_311 z where z.group_id=g.id and z.sender_id<>a and z.created_at>m.last_read_at),
 'mention',exists(select 1 from vuk_priv_private.group_messages_311 z where z.group_id=g.id and z.sender_id<>a and z.created_at>m.last_read_at and h in(select * from vuk_priv_private.comm_mentions_392(z.text)))) item,
 coalesce(l.created_at,g.created_at) activity
 from vuk_priv_private.group_members_311 m join vuk_priv_private.groups_311 g on g.id=m.group_id
 left join lateral(select z.id,z.created_at from vuk_priv_private.group_messages_311 z where z.group_id=g.id order by z.created_at desc,z.id desc limit 1) l on true
 where m.user_id=a) q;
 select coalesce(jsonb_agg(vuk_priv_private.group_card_311(i.group_id,a)||jsonb_build_object('invited_by',coalesce(u.handle,'')) order by i.created_at desc),'[]'::jsonb) into inv
 from vuk_priv_private.group_invites_311 i left join public.vuk_users u on u.auth_user_id=i.invited_by where i.target_id=a;
 return jsonb_build_object('groups',gs,'invites',inv);
end $$;
create or replace function vuk_priv_private.group_discover_311(p_query text default '') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); q text:=left(lower(btrim(coalesce(p_query,''))),80);
begin
 return coalesce((select jsonb_agg(vuk_priv_private.group_card_311(x.id,a) order by x.name) from (
  select g.id,g.name from vuk_priv_private.groups_311 g where g.visibility='open'
  and not exists(select 1 from vuk_priv_private.group_members_311 m where m.group_id=g.id and m.user_id=a)
  and not exists(select 1 from vuk_priv_private.group_bans_311 b where b.group_id=g.id and b.user_id=a)
  and (q='' or strpos(lower(g.name||' '||g.description),q)>0) order by g.name limit 50) x),'[]'::jsonb);
end $$;
create or replace function vuk_priv_private.group_detail_311(p_group uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); r text; g record; people jsonb; invites jsonb; bans jsonb; pin jsonb;
begin
 r:=vuk_priv_private.group_require_311(p_group,a);
 select * into g from vuk_priv_private.groups_311 where id=p_group;
 select coalesce(jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name,'role',m.role,'me',m.user_id=a) order by case m.role when 'owner' then 0 when 'admin' then 1 else 2 end,lower(u.name)),'[]'::jsonb) into people
 from vuk_priv_private.group_members_311 m join public.vuk_users u on u.auth_user_id=m.user_id where m.group_id=p_group;
 if r in('owner','admin') then
  select coalesce(jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name) order by i.created_at),'[]'::jsonb) into invites from vuk_priv_private.group_invites_311 i join public.vuk_users u on u.auth_user_id=i.target_id where i.group_id=p_group;
  select coalesce(jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name)),'[]'::jsonb) into bans from vuk_priv_private.group_bans_311 b join public.vuk_users u on u.auth_user_id=b.user_id where b.group_id=p_group;
 end if;
 if g.pinned_id is not null and exists(select 1 from vuk_priv_private.group_messages_311 m where m.id=g.pinned_id and m.group_id=p_group) then pin:=vuk_priv_private.group_message_json_311(g.pinned_id);end if;
 return vuk_priv_private.group_card_311(p_group,a)||jsonb_build_object('members',people,'invites',coalesce(invites,'[]'::jsonb),'bans',coalesce(bans,'[]'::jsonb),'pin',pin,'token',case when r in('owner','admin') then g.invite_token else null end);
end $$;
create or replace function vuk_priv_private.group_link_311(p_token text) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); g uuid;
begin
 if p_token is null or p_token !~ '^[0-9a-f]{64}$' then raise exception 'VUK_GROUP_LINK';end if;
 select id into g from vuk_priv_private.groups_311 where invite_token=p_token;
 if g is null or exists(select 1 from vuk_priv_private.group_bans_311 where group_id=g and user_id=a) then raise exception 'VUK_GROUP_LINK';end if;
 return vuk_priv_private.group_card_311(g,a);
end $$;
create or replace function vuk_priv_private.group_join_311(p_group uuid,p_token text default null) returns uuid language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();g record;
begin
 select * into g from vuk_priv_private.groups_311 where id=p_group for update;
 if not found then raise exception 'VUK_GROUP_ACCESS';end if;
 if vuk_priv_private.group_role_311(p_group,a) is not null then return p_group;end if;
 if exists(select 1 from vuk_priv_private.group_bans_311 where group_id=p_group and user_id=a) then raise exception 'VUK_GROUP_ACCESS';end if;
 if p_token is not null and (p_token !~ '^[0-9a-f]{64}$' or g.invite_token is distinct from p_token) then raise exception 'VUK_GROUP_LINK';end if;
 if p_token is null and g.visibility<>'open' and not exists(select 1 from vuk_priv_private.group_invites_311 where group_id=p_group and target_id=a) then raise exception 'VUK_GROUP_ACCESS';end if;
 if (select count(*) from vuk_priv_private.group_members_311 where group_id=p_group)>=100 or (select count(*) from vuk_priv_private.group_members_311 where user_id=a)>=100 then raise exception 'VUK_GROUP_LIMIT';end if;
 insert into vuk_priv_private.group_members_311(group_id,user_id) values(p_group,a) on conflict do nothing;
 delete from vuk_priv_private.group_invites_311 where group_id=p_group and target_id=a;return p_group;
end $$;
create or replace function vuk_priv_private.group_decline_311(p_group uuid) returns boolean language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();
begin delete from vuk_priv_private.group_invites_311 where group_id=p_group and target_id=a;return true;end $$;

-- Verify a file's real Storage owner and group-specific path before registering it.
create or replace function vuk_priv_private.group_media_311(g uuid,a uuid,p_media jsonb) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare k text;path text;url text;meta jsonb;sz bigint;mime text;w jsonb;dur integer;nm text;
begin
 if p_media is null or p_media='null'::jsonb then return null;end if;
 if jsonb_typeof(p_media)<>'object' or length(p_media::text)>6000 then raise exception 'VUK_GROUP_MEDIA';end if;
 k:=p_media->>'mediaType';url:=p_media->>'url';path:=vuk_priv_private.media_path_391(url);
 if k is null or k not in('photo','video','file','voice') or path is null or path !~ ('^groupfiles/'||g::text||'/'||a::text||'/[a-zA-Z0-9_-]+\.[a-zA-Z0-9]{1,8}$') then raise exception 'VUK_GROUP_MEDIA';end if;
 select metadata into meta from storage.objects where bucket_id='vuk_media' and name=path and owner_id=a::text;
 if not found or coalesce(meta->>'size','') !~ '^[0-9]+$' then raise exception 'VUK_GROUP_MEDIA';end if;
 sz:=(meta->>'size')::bigint;mime:=lower(split_part(coalesce(meta->>'mimetype',''),';',1));
 if sz<=0 or sz>20971520 then raise exception 'VUK_GROUP_MEDIA';end if;
 if k='photo' and mime not in('image/jpeg','image/png','image/webp','image/gif','image/avif') then raise exception 'VUK_GROUP_MEDIA';end if;
 if k='video' and mime not in('video/mp4','video/quicktime','video/webm') then raise exception 'VUK_GROUP_MEDIA';end if;
 if k='voice' and mime not in('audio/mp4','audio/webm','audio/mpeg','audio/aac','audio/ogg') then raise exception 'VUK_GROUP_MEDIA';end if;
 nm:=left(coalesce(nullif(btrim(p_media->>'filename'),''),'Вкладення'),120);
 if k='voice' then
  if coalesce(p_media->>'duration','') ~ '^[0-9]{1,3}$' then dur:=least(60,greatest(1,(p_media->>'duration')::integer));end if;
  w:=p_media->'waveform';
  if jsonb_typeof(w)='array' then
   if jsonb_array_length(w) not between 12 and 64 or exists(select 1 from jsonb_array_elements(w) v where case when jsonb_typeof(v)='number' then (v #>> '{}')::numeric not between 0 and 100 else true end) then w:=null;end if;
  else w:=null;end if;
 end if;
 return jsonb_strip_nulls(jsonb_build_object('mediaType',k,'url',url,'filename',nm,'size',sz,'mimeType',mime,'duration',dur,'waveform',w));
end $$;
create or replace function vuk_priv_private.group_send_311(p_group uuid,p_id uuid,p_text text,p_media jsonb default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();m jsonb;txt text:=btrim(coalesce(p_text,''));old record;
begin
 perform 1 from vuk_priv_private.groups_311 where id=p_group for share;perform vuk_priv_private.group_require_311(p_group,a);
 if p_id is null or length(txt)>4000 then raise exception 'VUK_GROUP_FORMAT';end if;
 select group_id,sender_id into old from vuk_priv_private.group_messages_311 where id=p_id;
 if found then if old.group_id=p_group and old.sender_id=a then return vuk_priv_private.group_message_json_311(p_id);else raise exception 'VUK_GROUP_FORMAT';end if;end if;
 if (select count(*) from vuk_priv_private.group_messages_311 where sender_id=a and created_at>now()-interval '1 minute')>=60 then raise exception 'VUK_GROUP_LIMIT';end if;
 m:=vuk_priv_private.group_media_311(p_group,a,p_media);
 if txt='' and m is null then raise exception 'VUK_GROUP_FORMAT';end if;
 insert into vuk_priv_private.group_messages_311(id,group_id,sender_id,text,media) values(p_id,p_group,a,txt,m);
 return vuk_priv_private.group_message_json_311(p_id);
end $$;
create or replace function vuk_priv_private.group_messages_read_311(p_group uuid,p_mode text default 'all',p_query text default '',p_before timestamptz default null,p_before_id uuid default null,p_limit integer default 40) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();q text:=left(lower(btrim(coalesce(p_query,''))),200);
begin
 perform vuk_priv_private.group_require_311(p_group,a);
 return coalesce((select jsonb_agg(vuk_priv_private.group_message_json_311(x.id) order by x.created_at desc,x.id desc) from (
  select m.id,m.created_at from vuk_priv_private.group_messages_311 m where m.group_id=p_group
  and (p_before is null or (m.created_at,m.id)<(p_before,coalesce(p_before_id,'00000000-0000-0000-0000-000000000000'::uuid)))
  and case p_mode when 'all' then true when 'search' then q<>'' and strpos(lower(m.text||' '||coalesce(m.media->>'filename','')),q)>0
   when 'photos' then m.media->>'mediaType'='photo' when 'videos' then m.media->>'mediaType'='video'
   when 'files' then m.media->>'mediaType'='file' when 'voice' then m.media->>'mediaType'='voice' when 'links' then m.text~*'https?://'
   else false end
  order by m.created_at desc,m.id desc limit greatest(1,least(coalesce(p_limit,40),60))) x),'[]'::jsonb);
end $$;
create or replace function vuk_priv_private.group_read_311(p_group uuid,p_through timestamptz) returns boolean language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();
begin
 perform vuk_priv_private.group_require_311(p_group,a);
 if p_through is not null then update vuk_priv_private.group_members_311 set last_read_at=greatest(last_read_at,least(p_through,clock_timestamp())) where group_id=p_group and user_id=a;end if;
 return true;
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
 if r not in('owner','admin') then raise exception 'VUK_GROUP_ROLE';end if;
 if p_action='edit' then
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
  select id into message from vuk_priv_private.group_messages_311 where group_id=p_group and id::text=p_target;
  if message is null then raise exception 'VUK_GROUP_FORMAT';end if;
  update vuk_priv_private.groups_311 set pinned_id=message where id=p_group;
 elsif p_action='unpin' then update vuk_priv_private.groups_311 set pinned_id=null where id=p_group;
 elsif p_action in('invite','cancel_invite','kick','promote','demote','transfer','unban') then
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

-- New Storage access applies only to exact referenced group objects and current members.
create or replace function vuk_priv_private.group_media_read_311(object_path text,object_owner text) returns boolean language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();g uuid;
begin
 if a is null or vuk_priv_private.actor_handle() is null or object_owner is null or object_path is null or object_path !~ '^groupfiles/[0-9a-f-]{36}/[0-9a-f-]{36}/[a-zA-Z0-9_-]+\.[a-zA-Z0-9]{1,8}$' then return false;end if;
 if split_part(object_path,'/',3)<>object_owner then return false;end if;
 begin g:=split_part(object_path,'/',2)::uuid;exception when invalid_text_representation then return false;end;
 if vuk_priv_private.group_role_311(g,a) is null then return false;end if;
 return exists(select 1 from vuk_priv_private.groups_311 x where x.id=g and x.avatar_owner::text=object_owner and vuk_priv_private.media_single_391(x.avatar,object_path))
 or exists(select 1 from vuk_priv_private.group_messages_311 m where m.group_id=g and m.sender_id::text=object_owner and vuk_priv_private.media_single_391(m.media->>'url',object_path));
end $$;
drop policy if exists vuk_group_media_read_311 on storage.objects;
create policy vuk_group_media_read_311 on storage.objects for select to authenticated using(bucket_id='vuk_media' and vuk_priv_private.group_media_read_311(name,owner_id));

-- Narrow authenticated public invoker wrappers. Helper functions are not executable by clients.
create or replace function public.vuk_group_create_311(p_name text,p_description text,p_visibility text) returns uuid language sql security invoker set search_path='' as $$select vuk_priv_private.group_create_311(p_name,p_description,p_visibility)$$;
create or replace function public.vuk_group_list_311() returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.group_list_311()$$;
create or replace function public.vuk_group_discover_311(p_query text default '') returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.group_discover_311(p_query)$$;
create or replace function public.vuk_group_detail_311(p_group uuid) returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.group_detail_311(p_group)$$;
create or replace function public.vuk_group_link_311(p_token text) returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.group_link_311(p_token)$$;
create or replace function public.vuk_group_join_311(p_group uuid,p_token text default null) returns uuid language sql security invoker set search_path='' as $$select vuk_priv_private.group_join_311(p_group,p_token)$$;
create or replace function public.vuk_group_decline_311(p_group uuid) returns boolean language sql security invoker set search_path='' as $$select vuk_priv_private.group_decline_311(p_group)$$;
create or replace function public.vuk_group_send_311(p_group uuid,p_id uuid,p_text text,p_media jsonb default null) returns jsonb language sql security invoker set search_path='' as $$select vuk_priv_private.group_send_311(p_group,p_id,p_text,p_media)$$;
create or replace function public.vuk_group_messages_311(p_group uuid,p_mode text default 'all',p_query text default '',p_before timestamptz default null,p_before_id uuid default null,p_limit integer default 40) returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.group_messages_read_311(p_group,p_mode,p_query,p_before,p_before_id,p_limit)$$;
create or replace function public.vuk_group_read_311(p_group uuid,p_through timestamptz) returns boolean language sql security invoker set search_path='' as $$select vuk_priv_private.group_read_311(p_group,p_through)$$;
create or replace function public.vuk_group_manage_311(p_group uuid,p_action text,p_target text default null,p_value jsonb default null) returns boolean language sql security invoker set search_path='' as $$select vuk_priv_private.group_manage_311(p_group,p_action,p_target,p_value)$$;
do $$declare f record;begin
 for f in select p.oid::regprocedure as signature from pg_proc p join pg_namespace n on n.oid=p.pronamespace where (n.nspname='vuk_priv_private' and p.proname like 'group_%_311') or(n.nspname='public' and p.proname like 'vuk_group_%_311') loop
  execute format('revoke all on function %s from public,anon,authenticated',f.signature);
 end loop;
end $$;
grant execute on function vuk_priv_private.group_create_311(text,text,text),vuk_priv_private.group_list_311(),vuk_priv_private.group_discover_311(text),vuk_priv_private.group_detail_311(uuid),vuk_priv_private.group_link_311(text),vuk_priv_private.group_join_311(uuid,text),vuk_priv_private.group_decline_311(uuid),vuk_priv_private.group_send_311(uuid,uuid,text,jsonb),vuk_priv_private.group_messages_read_311(uuid,text,text,timestamptz,uuid,integer),vuk_priv_private.group_read_311(uuid,timestamptz),vuk_priv_private.group_manage_311(uuid,text,text,jsonb),vuk_priv_private.group_media_read_311(text,text) to authenticated;
grant execute on function public.vuk_group_create_311(text,text,text),public.vuk_group_list_311(),public.vuk_group_discover_311(text),public.vuk_group_detail_311(uuid),public.vuk_group_link_311(text),public.vuk_group_join_311(uuid,text),public.vuk_group_decline_311(uuid),public.vuk_group_send_311(uuid,uuid,text,jsonb),public.vuk_group_messages_311(uuid,text,text,timestamptz,uuid,integer),public.vuk_group_read_311(uuid,timestamptz),public.vuk_group_manage_311(uuid,text,text,jsonb) to authenticated;
