-- VUK 3.15.0: shared disappearing-message timer for private chats.
-- Existing history is unchanged. Only new messages inherit the active timer.
alter table public.vuk_messages add column if not exists expires_at_315 timestamptz;
create index if not exists vuk_message_expiry_315 on public.vuk_messages(expires_at_315) where expires_at_315 is not null;
create table if not exists vuk_priv_private.chat_timers_315(
 a_id uuid not null references auth.users(id) on delete cascade,
 b_id uuid not null references auth.users(id) on delete cascade,
 seconds integer not null check(seconds in (0,300,3600,86400,604800)),
 updated_at timestamptz not null default now(),
 primary key(a_id,b_id),check(a_id<b_id)
);
alter table vuk_priv_private.chat_timers_315 enable row level security;
revoke all on vuk_priv_private.chat_timers_315 from public,anon,authenticated;
-- Timers are accessible only through participant-scoped functions.
create or replace function vuk_priv_private.chat_timer_get_315(p_peer text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();b uuid:=vuk_priv_private.id_for(p_peer);n integer;
begin
 if b is null or a=b then raise exception 'VUK_PRIV_TARGET';end if;
 select seconds into n from vuk_priv_private.chat_timers_315 where a_id=least(a,b) and b_id=greatest(a,b);
 return jsonb_build_object('seconds',coalesce(n,0),'server_time',clock_timestamp());
end $$;
create or replace function vuk_priv_private.chat_timer_set_315(p_peer text,p_seconds integer) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();b uuid:=vuk_priv_private.id_for(p_peer);
begin
 if b is null or a=b then raise exception 'VUK_PRIV_TARGET';end if;
 if not vuk_priv_private.permitted(p_peer,'message') then raise exception 'VUK_PRIV_MESSAGE';end if;
 if p_seconds is null or p_seconds not in(0,300,3600,86400,604800) then raise exception 'VUK_CHAT_TIMER';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(least(a,b)::text||':'||greatest(a,b)::text,315));
 insert into vuk_priv_private.chat_timers_315(a_id,b_id,seconds) values(least(a,b),greatest(a,b),p_seconds)
 on conflict(a_id,b_id) do update set seconds=excluded.seconds,updated_at=clock_timestamp();
 return jsonb_build_object('seconds',p_seconds,'server_time',clock_timestamp());
end $$;
create or replace function public.vuk_chat_timer_get_315(p_peer text) returns jsonb
language sql security invoker set search_path='' as $$select vuk_priv_private.chat_timer_get_315(p_peer)$$;
create or replace function public.vuk_chat_timer_set_315(p_peer text,p_seconds integer) returns jsonb
language sql security invoker set search_path='' as $$select vuk_priv_private.chat_timer_set_315(p_peer,p_seconds)$$;
revoke all on function vuk_priv_private.chat_timer_get_315(text),vuk_priv_private.chat_timer_set_315(text,integer),public.vuk_chat_timer_get_315(text),public.vuk_chat_timer_set_315(text,integer) from public,anon,authenticated;
grant execute on function vuk_priv_private.chat_timer_get_315(text),vuk_priv_private.chat_timer_set_315(text,integer),public.vuk_chat_timer_get_315(text),public.vuk_chat_timer_set_315(text,integer) to authenticated;

create or replace function vuk_priv_private.chat_expiry_insert_315() returns trigger
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.id_for(new.sender_handle);b uuid:=vuk_priv_private.id_for(new.receiver_handle);n integer;target public.vuk_messages%rowtype;target_id text;is_reaction boolean:=coalesce(new.shared_post->>'mediaType','')='reaction';stamp timestamptz:=clock_timestamp();
begin
 new.expires_at_315:=null;
 if a is not null and b is not null and a<>b then
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(least(a,b)::text||':'||greatest(a,b)::text,315));
  select seconds into n from vuk_priv_private.chat_timers_315 where a_id=least(a,b) and b_id=greatest(a,b);
  -- Server time is authoritative for timer-enabled messages.
  if coalesce(n,0)>0 then new.created_at:=stamp;new.expires_at_315:=stamp+make_interval(secs=>n);end if;
 end if;
 target_id:=case when is_reaction then new.shared_post->>'targetId' else new.shared_post->'reply'->>'id' end;
 if is_reaction or target_id is not null then
  select * into target from public.vuk_messages m where m.id=target_id
   and ((lower(m.sender_handle)=lower(new.sender_handle) and lower(m.receiver_handle)=lower(new.receiver_handle)) or (lower(m.receiver_handle)=lower(new.sender_handle) and lower(m.sender_handle)=lower(new.receiver_handle)))
   and coalesce(m.shared_post->>'mediaType','') not in ('reaction','deleted')
   and (m.expires_at_315 is null or m.expires_at_315>stamp);
  if not found then raise exception 'VUK_CHAT_TARGET_UNAVAILABLE';end if;
  if is_reaction then
   if coalesce(new.shared_post->>'emoji','invalid') not in ('','❤️','🔥','😂','👍','😮','😢') then raise exception 'VUK_CHAT_REACTION';end if;
   new.expires_at_315:=target.expires_at_315;
   new.created_at:=stamp;
   new.is_read:=true;
   new.shared_post:=jsonb_build_object('mediaType','reaction','targetId',target.id,'emoji',new.shared_post->>'emoji');
  elsif target.expires_at_315 is not null then
   -- Never preserve a disappearing message's text in a permanent reply preview.
   new.shared_post:=jsonb_set(new.shared_post,'{reply}',jsonb_build_object('id',target.id,'author','Відповідь','text','Зникаюче повідомлення','expiresAt',target.expires_at_315));
  end if;
 end if;
 return new;
end $$;
create or replace function vuk_priv_private.chat_expiry_guard_315() returns trigger language plpgsql set search_path='' as $$
begin
 if new.expires_at_315 is distinct from old.expires_at_315 then raise exception 'VUK_CHAT_EXPIRY_IMMUTABLE' using errcode='42501';end if;
 return new;
end $$;
revoke all on function vuk_priv_private.chat_expiry_insert_315(),vuk_priv_private.chat_expiry_guard_315() from public,anon,authenticated;
create trigger vuk_za_chat_expiry_insert_315 before insert on public.vuk_messages for each row execute function vuk_priv_private.chat_expiry_insert_315();
create trigger vuk_za_chat_expiry_guard_315 before update on public.vuk_messages for each row execute function vuk_priv_private.chat_expiry_guard_315();
create policy vuk_chat_expiry_read_315 on public.vuk_messages as restrictive for select to authenticated using(expires_at_315 is null or expires_at_315>now());
create policy vuk_chat_expiry_update_315 on public.vuk_messages as restrictive for update to authenticated using(expires_at_315 is null or expires_at_315>now()) with check(expires_at_315 is null or expires_at_315>now());
-- Cleanup bounded rows every minute. RLS hides them immediately at expiration.
create or replace function vuk_priv_private.chat_expiry_cleanup_315() returns integer language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 delete from public.vuk_messages where id in(select m.id from public.vuk_messages m where m.expires_at_315<=clock_timestamp() order by m.expires_at_315 limit 5000 for update skip locked);
 get diagnostics n=row_count;return n;
end $$;
revoke all on function vuk_priv_private.chat_expiry_cleanup_315() from public,anon,authenticated;
select cron.schedule('vuk-chat-expiry-315','* * * * *','select vuk_priv_private.chat_expiry_cleanup_315();');

create or replace function vuk_priv_private.media_read_391(object_path text,object_owner text)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid(); actor text:=vuk_priv_private.actor_handle();
begin
 if a is null or actor is null or object_path is null or object_path like '%/.emptyFolderPlaceholder' then return false;end if;
 if object_owner=a::text then return true;end if;
 if object_owner is null then
  return exists(select 1 from vuk_priv_private.media_legacy_avatar_391 l join public.vuk_users u on u.handle=l.handle
   where l.path=object_path and vuk_priv_private.media_path_391(u.avatar)=object_path and vuk_priv_private.profile_visible(u.handle));
 end if;
 return exists(select 1 from public.vuk_users u where u.auth_user_id::text=object_owner
   and vuk_priv_private.media_single_391(u.avatar,object_path) and vuk_priv_private.profile_visible(u.handle))
 or exists(select 1 from public.vuk_posts p join public.vuk_users u on lower(u.handle)=lower(p.handle)
   where u.auth_user_id::text=object_owner and vuk_priv_private.media_reference_391(p.image,object_path)
   and (vuk_priv_private.content_visible(p.handle,false) or vuk_priv_private.report_review('post',p.id)))
 or exists(select 1 from public.vuk_stories s join public.vuk_users u on lower(u.handle)=lower(s.handle)
   where u.auth_user_id::text=object_owner and vuk_priv_private.media_single_391(s.media_url,object_path)
   and (s.expires_at>now() or lower(s.handle)=lower(actor))
   and (vuk_priv_private.content_visible(s.handle,true) or vuk_priv_private.report_review('story',s.id)))
 or exists(select 1 from public.vuk_story_highlights h join public.vuk_users u on lower(u.handle)=lower(h.owner_handle)
   where u.auth_user_id::text=object_owner and vuk_priv_private.media_single_391(h.media_url,object_path)
   and (vuk_priv_private.content_visible(h.owner_handle,true) or vuk_priv_private.report_review('story',h.story_id)))
 or exists(select 1 from public.vuk_messages m join public.vuk_users u on lower(u.handle)=lower(m.sender_handle)
   where u.auth_user_id::text=object_owner and m.shared_post->>'mediaType' in ('voice','circle')
   and vuk_priv_private.media_single_391(m.shared_post->>'url',object_path)
   and (m.expires_at_315 is null or m.expires_at_315>now())
   and (lower(m.sender_handle)=lower(actor) or lower(m.receiver_handle)=lower(actor)));
end $$;

create or replace function vuk_priv_private.chat_attachment_read_310(object_path text,object_owner text)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();actor text:=vuk_priv_private.actor_handle();
begin
 if a is null or actor is null or object_owner is null or object_path is null or object_path not like 'chatfiles/'||object_owner||'/%' then return false;end if;
 return exists(select 1 from public.vuk_messages m join public.vuk_users u on lower(u.handle)=lower(m.sender_handle)
 where u.auth_user_id::text=object_owner and m.shared_post->>'mediaType' in ('photo','video','file')
 and vuk_priv_private.media_single_391(m.shared_post->>'url',object_path)
 and (m.expires_at_315 is null or m.expires_at_315>now())
   and (lower(m.sender_handle)=lower(actor) or lower(m.receiver_handle)=lower(actor)));
end $$;

create or replace function vuk_priv_private.chat_preferences_my_310() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();
begin
 if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('handle',u.handle,'muted',c.muted,'pinned_id',case when m.id is not null and m.expires_at_315 is null and coalesce(m.shared_post->>'mediaType','text') not in('reaction','deleted') then m.id else null end) order by lower(u.handle))
 from vuk_priv_private.chat_preferences_310 c join public.vuk_users u on u.auth_user_id=c.peer_id left join public.vuk_messages m on m.id=c.pinned_id
 where c.owner_id=a and (c.muted or c.pinned_id is not null)),'[]'::jsonb);
end $$;

create or replace function vuk_priv_private.chat_preferences_set_310(p_peer text,p_action text,p_id text default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); b uuid:=vuk_priv_private.id_for(p_peer); actor text:=vuk_priv_private.actor_handle();
begin
 if b is null or b=a then raise exception 'VUK_PRIV_TARGET';end if;
 if p_action not in('pin','unpin','mute','unmute') or p_action is null then raise exception 'VUK_CHAT_ACTION';end if;
 if p_action='pin' and not exists(select 1 from public.vuk_messages m where m.id=p_id and m.expires_at_315 is null
   and ((lower(m.sender_handle)=lower(actor) and lower(m.receiver_handle)=lower(p_peer)) or (lower(m.receiver_handle)=lower(actor) and lower(m.sender_handle)=lower(p_peer)))
   and coalesce(m.shared_post->>'mediaType','text') not in ('reaction','deleted')) then raise exception 'VUK_CHAT_PIN';end if;
 if not exists(select 1 from vuk_priv_private.chat_preferences_310 where owner_id=a and peer_id=b)
  and (select count(*) from vuk_priv_private.chat_preferences_310 where owner_id=a)>=500 then raise exception 'VUK_PRIV_LIMIT';end if;
 insert into vuk_priv_private.chat_preferences_310(owner_id,peer_id,pinned_id,muted) values(a,b,case when p_action='pin' then p_id else null end,p_action='mute')
 on conflict(owner_id,peer_id) do update set
  pinned_id=case when p_action='pin' then p_id when p_action='unpin' then null else chat_preferences_310.pinned_id end,
  muted=case when p_action='mute' then true when p_action='unmute' then false else chat_preferences_310.muted end;
 delete from vuk_priv_private.chat_preferences_310 where owner_id=a and peer_id=b and pinned_id is null and not muted;
 return vuk_priv_private.chat_preferences_my_310();
end $$;
