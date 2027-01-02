-- Protect shared room records; rooms are intentionally public to verified VUK accounts.
alter table public.vuk_rooms add column if not exists owner_id uuid references auth.users(id) on delete cascade default auth.uid();
alter table public.vuk_rooms alter column owner_id set default auth.uid();
alter table public.vuk_rooms enable row level security;
drop policy if exists vuk_rooms_all on public.vuk_rooms;
drop policy if exists vuk_room_read_312 on public.vuk_rooms;
drop policy if exists vuk_room_create_312 on public.vuk_rooms;
drop policy if exists vuk_room_owner_update_312 on public.vuk_rooms;
drop policy if exists vuk_room_owner_delete_312 on public.vuk_rooms;
revoke all on public.vuk_rooms from anon,public;
grant select,insert,update,delete on public.vuk_rooms to authenticated;
create policy vuk_room_read_312 on public.vuk_rooms for select to authenticated
 using ((select vuk_priv_private.actor_handle()) is not null);
create policy vuk_room_create_312 on public.vuk_rooms for insert to authenticated
 with check (owner_id=(select auth.uid()) and (select vuk_priv_private.actor_handle()) is not null
 and length(id) between 1 and 100 and length(btrim(title)) between 1 and 100 and coalesce(listeners,0) between 0 and 10000);
create policy vuk_room_owner_update_312 on public.vuk_rooms for update to authenticated
 using(owner_id=(select auth.uid()) and (select vuk_priv_private.actor_handle()) is not null)
 with check(owner_id=(select auth.uid()) and (select vuk_priv_private.actor_handle()) is not null
 and length(btrim(title)) between 1 and 100 and coalesce(listeners,0) between 0 and 10000);
create policy vuk_room_owner_delete_312 on public.vuk_rooms for delete to authenticated
 using(owner_id=(select auth.uid()) and (select vuk_priv_private.actor_handle()) is not null);


-- Verified actor handle is only the calling session's own handle; used by room RLS.
grant execute on function vuk_priv_private.actor_handle() to authenticated;

-- Opt-in Web Push. No message content, contact data or private keys in the browser.
create table if not exists vuk_priv_private.push_preferences_312 (
 user_id uuid primary key references auth.users(id) on delete cascade,
 dm boolean not null default true, groups boolean not null default true,
 likes boolean not null default true, comments boolean not null default true,
 reposts boolean not null default true, follows boolean not null default true,
 stories boolean not null default true, events boolean not null default true,
 dnd boolean not null default false
);
create table if not exists vuk_priv_private.push_config_312 (
 id boolean primary key default true check(id),
 worker_secret text not null default encode(extensions.gen_random_bytes(32),'hex'),
 public_key text, private_key text, last_worker_at timestamptz
);
insert into vuk_priv_private.push_config_312(id) values(true) on conflict do nothing;
create table if not exists vuk_priv_private.push_devices_312 (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 session_id uuid not null, endpoint text not null unique, p256dh text not null, auth_key text not null,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index if not exists push_device_user_312 on vuk_priv_private.push_devices_312(user_id);
create table if not exists vuk_priv_private.push_queue_312 (
 id uuid primary key default gen_random_uuid(),
 device_id uuid not null references vuk_priv_private.push_devices_312(id) on delete cascade,
 kind text not null check(kind in('dm','groups','likes','comments','reposts','follows','stories','events','test')),
 source_id text not null, actor_id uuid, group_id uuid,
 created_at timestamptz not null default now(), next_try timestamptz not null default now(),
 attempts int not null default 0, lease_id uuid, locked_until timestamptz,
 unique(device_id,kind,source_id)
);
create index if not exists push_queue_due_312 on vuk_priv_private.push_queue_312(next_try);
alter table vuk_priv_private.push_preferences_312 enable row level security;
alter table vuk_priv_private.push_config_312 enable row level security;
alter table vuk_priv_private.push_devices_312 enable row level security;
alter table vuk_priv_private.push_queue_312 enable row level security;
revoke all on vuk_priv_private.push_preferences_312,vuk_priv_private.push_config_312,vuk_priv_private.push_devices_312,vuk_priv_private.push_queue_312 from public,anon,authenticated;

create or replace function vuk_priv_private.push_endpoint_312(p text) returns boolean language sql immutable set search_path='' as $$
 select coalesce(length(p)<=2048 and p ~ '^https://(fcm\.googleapis\.com|updates\.push\.services\.mozilla\.com|([a-z0-9-]+\.)+push\.apple\.com|([a-z0-9-]+\.)+notify\.windows\.com)/[^[:space:]#]+$',false)
$$;

create or replace function vuk_priv_private.push_settings_312(p_action text,p_value jsonb default '{}'::jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); sid uuid; pref jsonb; ep text; key text; ak text; d uuid; pk text;
begin
 sid:=nullif(auth.jwt()->>'session_id','')::uuid;
 select public_key into pk from vuk_priv_private.push_config_312 where id=true;
 if p_action='save' then
  if jsonb_typeof(p_value)<>'object' or exists(select 1 from jsonb_each(p_value) x where x.key not in('dm','groups','likes','comments','reposts','follows','stories','events','dnd') or jsonb_typeof(x.value)<>'boolean') then raise exception 'VUK_PUSH_FORMAT';end if;
  insert into vuk_priv_private.push_preferences_312(user_id) values(a) on conflict do nothing;
  update vuk_priv_private.push_preferences_312 set
  dm=coalesce((p_value->>'dm')::boolean,dm),groups=coalesce((p_value->>'groups')::boolean,groups),
  likes=coalesce((p_value->>'likes')::boolean,likes),comments=coalesce((p_value->>'comments')::boolean,comments),
  reposts=coalesce((p_value->>'reposts')::boolean,reposts),follows=coalesce((p_value->>'follows')::boolean,follows),
  stories=coalesce((p_value->>'stories')::boolean,stories),events=coalesce((p_value->>'events')::boolean,events),dnd=coalesce((p_value->>'dnd')::boolean,dnd)
  where user_id=a;
 elsif p_action='subscribe' then
  ep:=p_value->>'endpoint'; key:=p_value->'keys'->>'p256dh'; ak:=p_value->'keys'->>'auth';
  if pk is null or sid is null or not exists(select 1 from auth.sessions s where s.id=sid and s.user_id=a) then raise exception 'VUK_PUSH_SESSION';end if;
  if not vuk_priv_private.push_endpoint_312(ep) or key is null or key !~ '^[A-Za-z0-9_-]{87}$' or ak is null or ak !~ '^[A-Za-z0-9_-]{22}$' then raise exception 'VUK_PUSH_FORMAT';end if;
  -- Re-registering a shared browser explicitly replaces its prior account binding and pending queue.
  delete from vuk_priv_private.push_devices_312 where endpoint=ep and (user_id<>a or session_id<>sid or p256dh<>key or auth_key<>ak);
  if not exists(select 1 from vuk_priv_private.push_devices_312 where endpoint=ep and user_id=a)
    and (select count(*) from vuk_priv_private.push_devices_312 where user_id=a)>=10 then raise exception 'VUK_PUSH_LIMIT';end if;
  insert into vuk_priv_private.push_preferences_312(user_id) values(a) on conflict do nothing;
  insert into vuk_priv_private.push_devices_312(user_id,session_id,endpoint,p256dh,auth_key) values(a,sid,ep,key,ak)
  on conflict(endpoint) do update set updated_at=now() where push_devices_312.user_id=a and push_devices_312.session_id=sid;
 elsif p_action='unsubscribe' then
  delete from vuk_priv_private.push_devices_312 where user_id=a and endpoint=p_value->>'endpoint';
 elsif p_action='logout' then
  delete from vuk_priv_private.push_devices_312 where user_id=a and session_id=sid;
 elsif p_action='test' then
  select id into d from vuk_priv_private.push_devices_312 where user_id=a and session_id=sid and endpoint=p_value->>'endpoint';
  if d is null then raise exception 'VUK_PUSH_DEVICE';end if;
  if not exists(select 1 from vuk_priv_private.push_preferences_312 where user_id=a and not dnd) then raise exception 'VUK_PUSH_DND';end if;
  if not exists(select 1 from vuk_priv_private.push_queue_312 where device_id=d and kind='test' and created_at>now()-interval '1 minute') then
   insert into vuk_priv_private.push_queue_312(device_id,kind,source_id) values(d,'test',gen_random_uuid()::text);
  end if;
 elsif p_action<>'get' or p_action is null then raise exception 'VUK_PUSH_FORMAT';end if;
 select to_jsonb(p)-'user_id' into pref from vuk_priv_private.push_preferences_312 p where user_id=a;
 return jsonb_build_object('public_key',pk,'prefs',coalesce(pref,'{"dm":true,"groups":true,"likes":true,"comments":true,"reposts":true,"follows":true,"stories":true,"events":true,"dnd":false}'::jsonb),
 'active',exists(select 1 from vuk_priv_private.push_devices_312 where user_id=a and session_id=sid and endpoint=p_value->>'endpoint'),
 'device_count',(select count(*) from vuk_priv_private.push_devices_312 where user_id=a));
end $$;
create or replace function public.vuk_push_settings_312(p_action text,p_value jsonb default '{}'::jsonb) returns jsonb language sql security invoker set search_path='' as $$select vuk_priv_private.push_settings_312(p_action,p_value)$$;
revoke all on function vuk_priv_private.push_settings_312(text,jsonb),public.vuk_push_settings_312(text,jsonb) from public,anon,authenticated;
grant execute on function vuk_priv_private.push_settings_312(text,jsonb),public.vuk_push_settings_312(text,jsonb) to authenticated;

-- Recheck membership, notification masks, read state, blocks and mutes on delivery.
create or replace function vuk_priv_private.push_allowed_312(a uuid,k text,actor uuid,g uuid,src text,p_check_read boolean) returns boolean
language plpgsql stable security definer set search_path='' as $$
declare p record; handle text;
begin
 select * into p from vuk_priv_private.push_preferences_312 where user_id=a;
 if not found or p.dnd or not (case k when 'dm' then p.dm when 'groups' then p.groups when 'likes' then p.likes when 'comments' then p.comments when 'reposts' then p.reposts when 'follows' then p.follows when 'stories' then p.stories when 'events' then p.events when 'test' then true else false end) then return false;end if;
 select u.handle into handle from public.vuk_users u where u.auth_user_id=a;
 if handle is null then return false;end if;
 if actor is not null and (a=actor or exists(select 1 from vuk_priv_private.blocks b where (owner_id=a and target_id=actor) or (owner_id=actor and target_id=a))) then return false;end if;
 if k in('dm','stories') then
  if exists(select 1 from vuk_priv_private.chat_preferences_310 c where owner_id=a and peer_id=actor and c.muted) then return false;end if;
  if p_check_read and not exists(select 1 from public.vuk_messages m where m.id=src and lower(m.receiver_handle)=lower(handle) and not coalesce(m.is_read,false)) then return false;end if;
 elsif k='groups' then
  if not exists(select 1 from vuk_priv_private.group_members_311 m where m.group_id=g and m.user_id=a and not m.muted and (not p_check_read or exists(select 1 from vuk_priv_private.group_messages_311 z where z.group_id=g and z.id::text=src and z.created_at>m.last_read_at))) then return false;end if;
 elsif k<>'test' and p_check_read then
  if not exists(select 1 from public.vuk_activity n where n.id::text=src and n.recipient_user_id=a and n.read_at is null) then return false;end if;
 end if;
 return true;
end $$;
create or replace function vuk_priv_private.push_enqueue_312(a uuid,k text,actor uuid,g uuid,src text) returns void
language plpgsql security definer set search_path='' as $$
begin
 if a is null or not vuk_priv_private.push_allowed_312(a,k,actor,g,src,false) then return;end if;
 insert into vuk_priv_private.push_queue_312(device_id,kind,source_id,actor_id,group_id)
 select d.id,k,src,actor,g from vuk_priv_private.push_devices_312 d
 join auth.sessions s on s.id=d.session_id and s.user_id=d.user_id
 where d.user_id=a on conflict do nothing;
end $$;
create or replace function vuk_priv_private.push_message_312() returns trigger language plpgsql security definer set search_path='' as $$
declare k text;
begin
 if coalesce(new.is_read,false) or coalesce(new.shared_post->>'mediaType','') in ('reaction','deleted') then return new;end if;
 k:=case when new.shared_post->>'mediaType' in('story-reply','story-reaction') and (new.shared_post->>'reaction'='true' or new.shared_post->>'mediaType'='story-reaction') then 'stories' else 'dm' end;
 perform vuk_priv_private.push_enqueue_312(vuk_priv_private.id_for(new.receiver_handle),k,vuk_priv_private.id_for(new.sender_handle),null,new.id);return new;
 exception when others then raise warning 'VUK push message enqueue failed';return new;
end $$;
create or replace function vuk_priv_private.push_group_312() returns trigger language plpgsql security definer set search_path='' as $$
declare a uuid;
begin
 for a in select user_id from vuk_priv_private.group_members_311 where group_id=new.group_id and user_id<>new.sender_id and not muted loop
 perform vuk_priv_private.push_enqueue_312(a,'groups',new.sender_id,new.group_id,new.id::text);end loop;return new;
 exception when others then raise warning 'VUK push group enqueue failed';return new;
end $$;
create or replace function vuk_priv_private.push_activity_312() returns trigger language plpgsql security definer set search_path='' as $$
declare k text;
begin
 k:=case new.kind when 'like' then 'likes' when 'comment' then 'comments' when 'reply' then 'comments' when 'repost' then 'reposts' when 'follow' then 'follows' when 'follow_request' then 'follows' when 'follow_request_accepted' then 'follows' when 'follow_request_rejected' then 'follows' else 'events' end;
 if new.read_at is null then perform vuk_priv_private.push_enqueue_312(new.recipient_user_id,k,vuk_priv_private.id_for(new.actor_handle),null,new.id::text);end if;return new;
 exception when others then raise warning 'VUK push activity enqueue failed';return new;
end $$;
drop trigger if exists vuk_push_message_312 on public.vuk_messages;
create trigger vuk_push_message_312 after insert on public.vuk_messages for each row execute function vuk_priv_private.push_message_312();
drop trigger if exists vuk_push_group_312 on vuk_priv_private.group_messages_311;
create trigger vuk_push_group_312 after insert on vuk_priv_private.group_messages_311 for each row execute function vuk_priv_private.push_group_312();
drop trigger if exists vuk_push_activity_312 on public.vuk_activity;
create trigger vuk_push_activity_312 after insert on public.vuk_activity for each row execute function vuk_priv_private.push_activity_312();

-- Worker-only RPC. Secret is generated in the database, never placed in the repository.
create or replace function public.vuk_push_worker_312(p_secret text,p_action text,p_args jsonb default '{}'::jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare cfg record; outbox jsonb; lease uuid:=gen_random_uuid(); item record; result text; row_id uuid; d uuid;
begin
 if current_setting('role',true)<>'service_role' then raise exception 'VUK_PUSH_WORKER';end if;
 select * into cfg from vuk_priv_private.push_config_312 where push_config_312.id=true;
 if p_secret is null or cfg.worker_secret is distinct from p_secret then raise exception 'VUK_PUSH_WORKER';end if;
 if p_action='init' then
  if cfg.public_key is null and coalesce(p_args->>'public_key','') ~ '^[A-Za-z0-9_-]{87}$' and coalesce(p_args->>'private_key','') ~ '^[A-Za-z0-9_-]{43}$' then
   update vuk_priv_private.push_config_312 set public_key=p_args->>'public_key',private_key=p_args->>'private_key' where push_config_312.id=true and public_key is null;
  end if;
  update vuk_priv_private.push_config_312 set last_worker_at=now() where push_config_312.id=true returning * into cfg;
  return jsonb_build_object('public_key',cfg.public_key,'private_key',cfg.private_key);
 elsif p_action='claim' then
  delete from vuk_priv_private.push_devices_312 x where not exists(select 1 from auth.sessions s where s.id=x.session_id and s.user_id=x.user_id);
  delete from vuk_priv_private.push_queue_312 q where q.created_at<now()-interval '15 minutes' or q.attempts>=4
  or not exists(select 1 from vuk_priv_private.push_devices_312 x where x.id=q.device_id and vuk_priv_private.push_allowed_312(x.user_id,q.kind,q.actor_id,q.group_id,q.source_id,true));
  with picked as (select q.id from vuk_priv_private.push_queue_312 q where q.next_try<=now() and (q.locked_until is null or q.locked_until<now()) order by q.created_at limit 30 for update skip locked),
  claimed as (update vuk_priv_private.push_queue_312 q set lease_id=lease,locked_until=now()+interval '2 minutes',attempts=q.attempts+1 from picked where q.id=picked.id returning q.*)
  select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'device_id',q.device_id,'kind',q.kind,'endpoint',x.endpoint,'p256dh',x.p256dh,'auth',x.auth_key,'lease',lease)),'[]'::jsonb) into outbox
  from claimed q join vuk_priv_private.push_devices_312 x on x.id=q.device_id;
  return outbox;
 elsif p_action='finish' then
  if jsonb_typeof(p_args->'results')<>'array' or jsonb_array_length(p_args->'results')>30 then raise exception 'VUK_PUSH_FORMAT';end if;
  for item in select value from jsonb_array_elements(p_args->'results') loop
   row_id:=(item.value->>'id')::uuid;lease:=(item.value->>'lease')::uuid;result:=item.value->>'result';
   select q.device_id into d from vuk_priv_private.push_queue_312 q where q.id=row_id and q.lease_id=lease;
   if not found then continue;end if;
   if result='gone' then delete from vuk_priv_private.push_devices_312 where push_devices_312.id=d;
   elsif result in('ok','drop') then delete from vuk_priv_private.push_queue_312 q where q.id=row_id and q.lease_id=lease;
   else update vuk_priv_private.push_queue_312 q set lease_id=null,locked_until=null,next_try=now()+ interval '1 minute'*q.attempts where q.id=row_id and q.lease_id=lease;
   end if;
  end loop;return '{"ok":true}'::jsonb;
 end if;
 raise exception 'VUK_PUSH_FORMAT';
end $$;
revoke all on function public.vuk_push_worker_312(text,text,jsonb) from public,anon,authenticated;
grant execute on function public.vuk_push_worker_312(text,text,jsonb) to service_role;
revoke all on function vuk_priv_private.push_endpoint_312(text),vuk_priv_private.push_allowed_312(uuid,text,uuid,uuid,text,boolean),vuk_priv_private.push_enqueue_312(uuid,text,uuid,uuid,text),vuk_priv_private.push_message_312(),vuk_priv_private.push_group_312(),vuk_priv_private.push_activity_312() from public,anon,authenticated;


create extension if not exists pg_cron with schema pg_catalog;
create extension if not exists pg_net with schema extensions;
-- Newly installed network extension must never expose the private request queue to app roles.
revoke select on net.http_request_queue from public,anon,authenticated;
create or replace function vuk_priv_private.push_tick_312() returns void language plpgsql security definer set search_path='' as $$
declare token text;
begin
 if exists(select 1 from vuk_priv_private.push_config_312 where public_key is null)
 or exists(select 1 from vuk_priv_private.push_queue_312 where next_try<=now() and (locked_until is null or locked_until<now()))
 or exists(select 1 from vuk_priv_private.push_queue_312 where created_at<now()-interval '15 minutes') then
  select worker_secret into token from vuk_priv_private.push_config_312 where id=true;
  perform net.http_post(url:='https://kiltyqfpoyhfdbahexfv.supabase.co/functions/v1/vuk-push-312',
   headers:=jsonb_build_object('Content-Type','application/json','x-vuk-worker',token),
   body:='{}'::jsonb,timeout_milliseconds:=55000);
 end if;
end $$;
revoke all on function vuk_priv_private.push_tick_312() from public,anon,authenticated;
select cron.schedule('vuk-web-push-312','* * * * *','select vuk_priv_private.push_tick_312()');


-- Short-lived one-time scheduler tickets; do not place a reusable secret in pg_net.
alter table vuk_priv_private.push_config_312 add column if not exists ticket_hash text;
alter table vuk_priv_private.push_config_312 add column if not exists ticket_expires timestamptz;
alter table vuk_priv_private.push_config_312 add column if not exists run_secret text;
alter table vuk_priv_private.push_config_312 add column if not exists run_expires timestamptz;
update vuk_priv_private.push_config_312 set worker_secret=encode(extensions.gen_random_bytes(32),'hex'),ticket_hash=null,ticket_expires=null,run_secret=null,run_expires=null;
create or replace function public.vuk_push_worker_312(p_secret text,p_action text,p_args jsonb default '{}'::jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare cfg record; outbox jsonb; lease uuid:=gen_random_uuid(); item record; result text; row_id uuid; d uuid;
begin
 if current_setting('role',true)<>'service_role' then raise exception 'VUK_PUSH_WORKER';end if;
 select * into cfg from vuk_priv_private.push_config_312 where push_config_312.id=true for update;
 if p_action='init' then
  if p_secret is null or cfg.ticket_hash is distinct from encode(extensions.digest(p_secret,'sha256'),'hex') or cfg.ticket_expires is null or cfg.ticket_expires<now() then raise exception 'VUK_PUSH_WORKER';end if;
  if cfg.run_expires is not null and cfg.run_expires>now() then raise exception 'VUK_PUSH_WORKER_BUSY';end if;
  update vuk_priv_private.push_config_312 set ticket_hash=null,ticket_expires=null,run_secret=encode(extensions.gen_random_bytes(32),'hex'),run_expires=now()+interval '2 minutes' where push_config_312.id=true;
  if cfg.public_key is null and coalesce(p_args->>'public_key','') ~ '^[A-Za-z0-9_-]{87}$' and coalesce(p_args->>'private_key','') ~ '^[A-Za-z0-9_-]{43}$' then
   update vuk_priv_private.push_config_312 set public_key=p_args->>'public_key',private_key=p_args->>'private_key' where push_config_312.id=true and public_key is null;
  end if;
  update vuk_priv_private.push_config_312 set last_worker_at=now() where push_config_312.id=true returning * into cfg;
  return jsonb_build_object('public_key',cfg.public_key,'private_key',cfg.private_key,'run_token',cfg.run_secret);
 end if;
 if p_secret is null or cfg.run_secret is distinct from p_secret or cfg.run_expires is null or cfg.run_expires<now() then raise exception 'VUK_PUSH_WORKER';end if;
 if p_action='claim' then
  delete from vuk_priv_private.push_devices_312 x where not exists(select 1 from auth.sessions s where s.id=x.session_id and s.user_id=x.user_id);
  delete from vuk_priv_private.push_queue_312 q where q.created_at<now()-interval '15 minutes' or q.attempts>=4
  or not exists(select 1 from vuk_priv_private.push_devices_312 x where x.id=q.device_id and vuk_priv_private.push_allowed_312(x.user_id,q.kind,q.actor_id,q.group_id,q.source_id,true));
  with picked as (select q.id from vuk_priv_private.push_queue_312 q where q.next_try<=now() and (q.locked_until is null or q.locked_until<now()) order by q.created_at limit 30 for update skip locked),
  claimed as (update vuk_priv_private.push_queue_312 q set lease_id=lease,locked_until=now()+interval '2 minutes',attempts=q.attempts+1 from picked where q.id=picked.id returning q.*)
  select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'device_id',q.device_id,'kind',q.kind,'endpoint',x.endpoint,'p256dh',x.p256dh,'auth',x.auth_key,'lease',lease)),'[]'::jsonb) into outbox
  from claimed q join vuk_priv_private.push_devices_312 x on x.id=q.device_id;
  return outbox;
 elsif p_action='finish' then
  if jsonb_typeof(p_args->'results')<>'array' or jsonb_array_length(p_args->'results')>30 then raise exception 'VUK_PUSH_FORMAT';end if;
  for item in select value from jsonb_array_elements(p_args->'results') loop
   row_id:=(item.value->>'id')::uuid;lease:=(item.value->>'lease')::uuid;result:=item.value->>'result';
   select q.device_id into d from vuk_priv_private.push_queue_312 q where q.id=row_id and q.lease_id=lease;
   if not found then continue;end if;
   if result='gone' then delete from vuk_priv_private.push_devices_312 where push_devices_312.id=d;
   elsif result in('ok','drop') then delete from vuk_priv_private.push_queue_312 q where q.id=row_id and q.lease_id=lease;
   else update vuk_priv_private.push_queue_312 q set lease_id=null,locked_until=null,next_try=now()+ interval '1 minute'*q.attempts where q.id=row_id and q.lease_id=lease;
   end if;
  end loop;update vuk_priv_private.push_config_312 set run_secret=null,run_expires=null where push_config_312.id=true;return '{"ok":true}'::jsonb;
 end if;
 raise exception 'VUK_PUSH_FORMAT';
end $$;

create or replace function vuk_priv_private.push_tick_312() returns void language plpgsql security definer set search_path='' as $$
declare token text;cfg record;
begin
 select * into cfg from vuk_priv_private.push_config_312 where id=true for update;
 if cfg.run_expires>now() or cfg.ticket_expires>now() then return;end if;
 if cfg.public_key is null
 or exists(select 1 from vuk_priv_private.push_queue_312 where next_try<=now() and (locked_until is null or locked_until<now()))
 or exists(select 1 from vuk_priv_private.push_queue_312 where created_at<now()-interval '15 minutes') then
  token:=encode(extensions.gen_random_bytes(32),'hex');
  update vuk_priv_private.push_config_312 set ticket_hash=encode(extensions.digest(token,'sha256'),'hex'),ticket_expires=now()+interval '45 seconds' where id=true;
  perform net.http_post(url:='https://kiltyqfpoyhfdbahexfv.supabase.co/functions/v1/vuk-push-312',
   headers:=jsonb_build_object('Content-Type','application/json','x-vuk-worker',token),
   body:='{}'::jsonb,timeout_milliseconds:=55000);
 end if;
end $$;
