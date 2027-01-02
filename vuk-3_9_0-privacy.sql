-- VUK 3.9.0: verified-account privacy, requests and block relationships.
-- Existing settings default to public, existing subscriptions are preserved.
create schema vuk_priv_private;
revoke all on schema vuk_priv_private from public,anon,authenticated;
grant usage on schema vuk_priv_private to anon,authenticated;
create table vuk_priv_private.settings(
 user_id uuid primary key references auth.users(id) on delete cascade,
 is_private boolean not null default false,
 messages text not null default 'all' check(messages in ('all','followers','following','nobody')),
 comments text not null default 'all' check(comments in ('all','followers','following','nobody')),
 story_replies text not null default 'all' check(story_replies in ('all','followers','following','nobody'))
);
create table vuk_priv_private.blocks(
 owner_id uuid not null references auth.users(id) on delete cascade,
 target_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(owner_id,target_id),check(owner_id<>target_id)
);
create index on vuk_priv_private.blocks(target_id,owner_id);
create table vuk_priv_private.story_hidden(
 owner_id uuid not null references auth.users(id) on delete cascade,
 target_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(),primary key(owner_id,target_id),check(owner_id<>target_id)
);
create table vuk_priv_private.requests(
 id uuid primary key default gen_random_uuid(),
 requester_id uuid not null references auth.users(id) on delete cascade,
 target_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(),unique(requester_id,target_id),check(requester_id<>target_id)
);
create index on vuk_priv_private.requests(target_id,created_at);
alter table vuk_priv_private.settings enable row level security;
alter table vuk_priv_private.blocks enable row level security;
alter table vuk_priv_private.story_hidden enable row level security;
alter table vuk_priv_private.requests enable row level security;
revoke all on all tables in schema vuk_priv_private from public,anon,authenticated;
create function vuk_priv_private.actor_handle() returns text language sql stable security definer set search_path='' as $$
 select handle from public.vuk_users where auth_user_id=(select auth.uid()) limit 1
$$;
create function vuk_priv_private.id_for(p_handle text) returns uuid language sql stable security definer set search_path='' as $$
 select auth_user_id from public.vuk_users where lower(handle)=lower(p_handle) limit 1
$$;
create function vuk_priv_private.blocked_pair(a uuid,b uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from vuk_priv_private.blocks where (owner_id=a and target_id=b) or (owner_id=b and target_id=a))
$$;
create function vuk_priv_private.follows(a text,b text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.vuk_follows where lower(follower_handle)=lower(a) and lower(following_handle)=lower(b))
$$;
create function vuk_priv_private.profile_visible(p_handle text) returns boolean language sql stable security definer set search_path='' as $$
 select (select auth.uid()) is not null and vuk_priv_private.actor_handle() is not null
 and exists(select 1 from public.vuk_users where lower(handle)=lower(p_handle))
 and not vuk_priv_private.blocked_pair((select auth.uid()),vuk_priv_private.id_for(p_handle))
$$;
create function vuk_priv_private.content_visible(p_handle text,p_story boolean default false) returns boolean language plpgsql stable security definer set search_path='' as $$
declare actor uuid:=auth.uid(); subject uuid:=vuk_priv_private.id_for(p_handle); a text:=vuk_priv_private.actor_handle();
begin
 if a is null or actor is null then return false;end if;
 if lower(p_handle)=lower(a) then return true;end if;
 if not vuk_priv_private.profile_visible(p_handle) then return false;end if;
 if p_story and exists(select 1 from vuk_priv_private.story_hidden where owner_id=subject and target_id=actor) then return false;end if;
 return not coalesce((select is_private from vuk_priv_private.settings where user_id=subject),false) or vuk_priv_private.follows(a,p_handle);
end $$;
-- Moderator access is limited to objects for which a report exists; it does not make a private feed public.
create function vuk_priv_private.report_review(p_type text,p_id text) returns boolean language sql stable security definer set search_path='' as $$
 select public.vuk_badge_can_moderate() and exists(select 1 from public.vuk_moderation_reports r where (r.target_type=p_type and r.target_id=p_id) or (p_type='post' and r.target_type='comment' and r.parent_id=p_id))
$$;
create function vuk_priv_private.post_visible(p_id text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.vuk_posts p where p.id=p_id and (vuk_priv_private.content_visible(p.handle,false) or vuk_priv_private.report_review('post',p.id)))
$$;
create function vuk_priv_private.story_visible(p_id text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.vuk_stories s where s.id=p_id and (s.expires_at>now() or vuk_priv_private.actor_handle()=s.handle) and vuk_priv_private.content_visible(s.handle,true))
 or exists(select 1 from public.vuk_story_highlights h where h.story_id=p_id and vuk_priv_private.content_visible(h.owner_handle,true))
$$;
create function vuk_priv_private.permitted(p_handle text,p_kind text) returns boolean language plpgsql stable security definer set search_path='' as $$
declare a text:=vuk_priv_private.actor_handle(); subject uuid:=vuk_priv_private.id_for(p_handle); rule text;
begin
 if a is null or not vuk_priv_private.profile_visible(p_handle) then return false;end if;
 if lower(a)=lower(p_handle) then return true;end if;
 select case p_kind when 'message' then messages when 'comment' then comments when 'story' then story_replies else 'nobody' end into rule from vuk_priv_private.settings where user_id=subject;
 rule:=coalesce(rule,'all');
 if p_kind='comment' and not vuk_priv_private.content_visible(p_handle,false) then return false;end if;
 if p_kind='story' and not vuk_priv_private.content_visible(p_handle,true) then return false;end if;
 return case rule when 'all' then true when 'followers' then vuk_priv_private.follows(a,p_handle) when 'following' then vuk_priv_private.follows(p_handle,a) else false end;
end $$;
create function vuk_priv_private.direct_follow(p_target text) returns boolean language sql stable security definer set search_path='' as $$
 select vuk_priv_private.profile_visible(p_target) and not coalesce((select is_private from vuk_priv_private.settings where user_id=vuk_priv_private.id_for(p_target)),false)
$$;
create function vuk_priv_private.assert_actor() returns uuid language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();
begin if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 if vuk_mod_private.restricted() then raise exception 'VUK_ACCOUNT_RESTRICTED';end if; return a;end $$;
create function vuk_priv_private.lock_pair(a uuid,b uuid) returns void language sql security definer set search_path='' as $$
 select pg_advisory_xact_lock(hashtextextended(least(a::text,b::text)||':'||greatest(a::text,b::text),3900))
$$;
-- Notification events keep private state out of message history.
alter table public.vuk_activity drop constraint vuk_activity_kind_check;
alter table public.vuk_activity add constraint vuk_activity_kind_check check(kind in
 ('like','repost','follow','comment','reply','badge_request','badge_approved','badge_rejected',
 'moderation_report','moderation_warning','moderation_suspend','moderation_ban','moderation_lift','moderation_appeal','moderation_appeal_resolved','moderation_report_resolved',
 'follow_request','follow_request_accepted','follow_request_rejected'));
create function vuk_priv_private.my_state() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid(); result jsonb;
begin
 if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 select jsonb_build_object('private',coalesce(s.is_private,false),'messages',coalesce(s.messages,'all'),'comments',coalesce(s.comments,'all'),'story_replies',coalesce(s.story_replies,'all')) into result from (select 1) x left join vuk_priv_private.settings s on s.user_id=a;
 return result||jsonb_build_object(
 'blocked',coalesce((select jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name) order by b.created_at desc) from vuk_priv_private.blocks b join public.vuk_users u on u.auth_user_id=b.target_id where b.owner_id=a),'[]'::jsonb),
 'hidden',coalesce((select jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name) order by h.created_at desc) from vuk_priv_private.story_hidden h join public.vuk_users u on u.auth_user_id=h.target_id where h.owner_id=a),'[]'::jsonb),
 'incoming',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'handle',u.handle,'name',u.name,'created_at',r.created_at) order by r.created_at desc) from vuk_priv_private.requests r join public.vuk_users u on u.auth_user_id=r.requester_id where r.target_id=a),'[]'::jsonb),
 'outgoing',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'handle',u.handle,'name',u.name,'created_at',r.created_at) order by r.created_at desc) from vuk_priv_private.requests r join public.vuk_users u on u.auth_user_id=r.target_id where r.requester_id=a),'[]'::jsonb));
end $$;
create function vuk_priv_private.save_settings(p_private boolean,p_messages text,p_comments text,p_story_replies text) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();
begin
 if p_private is null or p_messages is null or p_comments is null or p_story_replies is null or p_messages not in ('all','followers','following','nobody') or p_comments not in ('all','followers','following','nobody') or p_story_replies not in ('all','followers','following','nobody') then raise exception 'VUK_PRIV_FORMAT';end if;
 -- Existing approved followers are deliberately retained. Pending requests are not silently approved.
 insert into vuk_priv_private.settings(user_id,is_private,messages,comments,story_replies) values(a,p_private,p_messages,p_comments,p_story_replies)
 on conflict(user_id) do update set is_private=excluded.is_private,messages=excluded.messages,comments=excluded.comments,story_replies=excluded.story_replies;
 return vuk_priv_private.my_state();
end $$;
create function vuk_priv_private.access(p_handle text) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid(); subject uuid:=vuk_priv_private.id_for(p_handle); actor text:=vuk_priv_private.actor_handle(); vis boolean:=vuk_priv_private.profile_visible(p_handle); b boolean;
begin
 if a is null or actor is null then raise exception 'VUK_PRIV_AUTH';end if;
 if not vis then return jsonb_build_object('visible',false,'content',false,'messages',false,'comments',false,'story',false);end if;
 b:=coalesce((select is_private from vuk_priv_private.settings where user_id=subject),false);
 return jsonb_build_object('visible',true,'private',b,'content',vuk_priv_private.content_visible(p_handle,false),'stories',vuk_priv_private.content_visible(p_handle,true),
 'messages',vuk_priv_private.permitted(p_handle,'message'),'comments',vuk_priv_private.permitted(p_handle,'comment'),'story',vuk_priv_private.permitted(p_handle,'story') and vuk_priv_private.permitted(p_handle,'message'),
 'following',vuk_priv_private.follows(actor,p_handle),'requested',exists(select 1 from vuk_priv_private.requests where requester_id=a and target_id=subject));
end $$;
create function vuk_priv_private.follow_toggle(p_handle text) returns text language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); b uuid:=vuk_priv_private.id_for(p_handle); actor text:=vuk_priv_private.actor_handle(); target text; rid uuid;
begin
 if b is null or b=a then raise exception 'VUK_PRIV_TARGET';end if;
 perform vuk_priv_private.lock_pair(a,b);
 if vuk_priv_private.blocked_pair(a,b) then raise exception 'VUK_PRIV_BLOCKED';end if;
 select handle into target from public.vuk_users where auth_user_id=b;
 if vuk_priv_private.follows(actor,target) then
  delete from public.vuk_follows where lower(follower_handle)=lower(actor) and lower(following_handle)=lower(target);
  delete from vuk_priv_private.requests where requester_id=a and target_id=b;return 'none';
 end if;
 if exists(select 1 from vuk_priv_private.requests where requester_id=a and target_id=b) then
  delete from vuk_priv_private.requests where requester_id=a and target_id=b;return 'none';
 end if;
 if coalesce((select is_private from vuk_priv_private.settings where user_id=b),false) then
  if (select count(*) from vuk_priv_private.requests where requester_id=a)>=100 then raise exception 'VUK_PRIV_LIMIT';end if;
  insert into vuk_priv_private.requests(requester_id,target_id) values(a,b) returning id into rid;
  insert into public.vuk_activity(recipient_user_id,actor_handle,kind,source_key) values(b,actor,'follow_request',rid::text) on conflict do nothing;
  return 'requested';
 end if;
 insert into public.vuk_follows(follower_handle,following_handle) values(actor,target) on conflict do nothing;
 return 'following';
end $$;
create function vuk_priv_private.decide_request(p_id uuid,p_accept boolean) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); r vuk_priv_private.requests%rowtype; actor text:=vuk_priv_private.actor_handle(); requester text;
begin
 if p_accept is null then raise exception 'VUK_PRIV_FORMAT';end if;
 select * into r from vuk_priv_private.requests where id=p_id and target_id=a;
 if not found then raise exception 'VUK_PRIV_REQUEST';end if;
 perform vuk_priv_private.lock_pair(a,r.requester_id);
 select * into r from vuk_priv_private.requests where id=p_id and target_id=a for update;
 if not found then raise exception 'VUK_PRIV_REQUEST';end if;
 if vuk_priv_private.blocked_pair(a,r.requester_id) then raise exception 'VUK_PRIV_BLOCKED';end if;
 select handle into requester from public.vuk_users where auth_user_id=r.requester_id;
 if requester is null then raise exception 'VUK_PRIV_TARGET';end if;
 if p_accept then insert into public.vuk_follows(follower_handle,following_handle) values(requester,actor) on conflict do nothing;end if;
 delete from vuk_priv_private.requests where id=r.id;
 insert into public.vuk_activity(recipient_user_id,actor_handle,kind,source_key) values(r.requester_id,actor,case when p_accept then 'follow_request_accepted' else 'follow_request_rejected' end,r.id::text) on conflict do nothing;
 return vuk_priv_private.my_state();
end $$;
create function vuk_priv_private.relationship(p_handle text,p_kind text,p_on boolean) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); b uuid:=vuk_priv_private.id_for(p_handle); actor text:=vuk_priv_private.actor_handle(); target text;
begin
 if b is null or b=a then raise exception 'VUK_PRIV_TARGET';end if;
 if p_on is null or p_kind is null or p_kind not in ('block','hide') then raise exception 'VUK_PRIV_FORMAT';end if;
 perform vuk_priv_private.lock_pair(a,b);
 select handle into target from public.vuk_users where auth_user_id=b;
 if p_kind='block' then
  if p_on then
   insert into vuk_priv_private.blocks(owner_id,target_id) values(a,b) on conflict do nothing;
   delete from public.vuk_follows where (lower(follower_handle)=lower(actor) and lower(following_handle)=lower(target)) or (lower(follower_handle)=lower(target) and lower(following_handle)=lower(actor));
   delete from vuk_priv_private.requests where (requester_id=a and target_id=b) or (requester_id=b and target_id=a);
  else delete from vuk_priv_private.blocks where owner_id=a and target_id=b;end if;
 elsif p_on then insert into vuk_priv_private.story_hidden(owner_id,target_id) values(a,b) on conflict do nothing;
 else delete from vuk_priv_private.story_hidden where owner_id=a and target_id=b;end if;
 return vuk_priv_private.my_state();
end $$;
revoke all on all functions in schema vuk_priv_private from public,anon,authenticated;
grant execute on function vuk_priv_private.profile_visible(text),vuk_priv_private.content_visible(text,boolean),vuk_priv_private.report_review(text,text),vuk_priv_private.post_visible(text),vuk_priv_private.story_visible(text),vuk_priv_private.permitted(text,text),vuk_priv_private.direct_follow(text) to authenticated,anon;
grant execute on function vuk_priv_private.my_state(),vuk_priv_private.save_settings(boolean,text,text,text),vuk_priv_private.access(text),vuk_priv_private.follow_toggle(text),vuk_priv_private.decide_request(uuid,boolean),vuk_priv_private.relationship(text,text,boolean) to authenticated;
create function public.vuk_privacy_my_390() returns jsonb language sql stable security invoker set search_path='' as $$ select vuk_priv_private.my_state() $$;
create function public.vuk_privacy_save_390(p_private boolean,p_messages text,p_comments text,p_story_replies text) returns jsonb language sql security invoker set search_path='' as $$ select vuk_priv_private.save_settings(p_private,p_messages,p_comments,p_story_replies) $$;
create function public.vuk_privacy_access_390(p_handle text) returns jsonb language sql stable security invoker set search_path='' as $$ select vuk_priv_private.access(p_handle) $$;
create function public.vuk_privacy_follow_390(p_handle text) returns text language sql security invoker set search_path='' as $$ select vuk_priv_private.follow_toggle(p_handle) $$;
create function public.vuk_privacy_decide_390(p_id uuid,p_accept boolean) returns jsonb language sql security invoker set search_path='' as $$ select vuk_priv_private.decide_request(p_id,p_accept) $$;
create function public.vuk_privacy_relationship_390(p_handle text,p_kind text,p_on boolean) returns jsonb language sql security invoker set search_path='' as $$ select vuk_priv_private.relationship(p_handle,p_kind,p_on) $$;
do $$declare f text;begin foreach f in array array['vuk_privacy_my_390()','vuk_privacy_save_390(boolean,text,text,text)','vuk_privacy_access_390(text)','vuk_privacy_follow_390(text)','vuk_privacy_decide_390(uuid,boolean)','vuk_privacy_relationship_390(text,text,boolean)'] loop
 execute 'revoke all on function public.'||f||' from public,anon,authenticated';execute 'grant execute on function public.'||f||' to authenticated';end loop;end $$;

-- Existing permissive policies are intersected with these restrictive rules.
create policy vuk_priv_profile_read_390 on public.vuk_users as restrictive for select to anon,authenticated using(vuk_priv_private.profile_visible(handle));
create policy vuk_priv_post_read_390 on public.vuk_posts as restrictive for select to authenticated using(vuk_priv_private.content_visible(handle,false) or vuk_priv_private.report_review('post',id));
create policy vuk_priv_story_read_390 on public.vuk_stories as restrictive for select to authenticated using(vuk_priv_private.content_visible(handle,true) or vuk_priv_private.report_review('story',id));
create policy vuk_priv_highlight_read_390 on public.vuk_story_highlights as restrictive for select to authenticated using(vuk_priv_private.content_visible(owner_handle,true) or vuk_priv_private.report_review('story',story_id));
create policy vuk_priv_follow_read_390 on public.vuk_follows as restrictive for select to anon,authenticated using(vuk_priv_private.profile_visible(follower_handle) and vuk_priv_private.profile_visible(following_handle));
create policy vuk_priv_follow_add_390 on public.vuk_follows as restrictive for insert to authenticated with check(vuk_priv_private.direct_follow(following_handle));
create policy vuk_priv_engagement_read_390 on public.vuk_post_engagement as restrictive for select to authenticated using(vuk_priv_private.post_visible(post_id) and vuk_priv_private.profile_visible(handle));
create policy vuk_priv_engagement_add_390 on public.vuk_post_engagement as restrictive for insert to authenticated with check(vuk_priv_private.post_visible(post_id));
create policy vuk_priv_reaction_add_390 on public.vuk_story_reactions as restrictive for insert to authenticated with check(vuk_priv_private.story_visible(story_id));
create policy vuk_priv_reaction_update_390 on public.vuk_story_reactions as restrictive for update to authenticated using(vuk_priv_private.story_visible(story_id)) with check(vuk_priv_private.story_visible(story_id));

-- Guard writes even from existing security-definer RPCs and old clients.
create function vuk_priv_private.message_guard() returns trigger language plpgsql security definer set search_path='' as $$
declare actor text:=vuk_priv_private.actor_handle(); st text;
begin
 if actor is null then return new;end if;
 if lower(new.sender_handle)<>lower(actor) then raise exception 'VUK_PRIV_SENDER';end if;
 if not vuk_priv_private.permitted(new.receiver_handle,'message') then raise exception 'VUK_PRIV_MESSAGE';end if;
 if new.shared_post->>'mediaType' in ('story-reply','story-reaction') then
  st:=new.shared_post->>'storyId';
  if not vuk_priv_private.permitted(new.receiver_handle,'story') or not vuk_priv_private.story_visible(st) or not (exists(select 1 from public.vuk_stories s where s.id=st and lower(s.handle)=lower(new.receiver_handle)) or exists(select 1 from public.vuk_story_highlights h where h.story_id=st and lower(h.owner_handle)=lower(new.receiver_handle))) then raise exception 'VUK_PRIV_STORY_REPLY';end if;
 end if;
 return new;
end $$;
revoke all on function vuk_priv_private.message_guard() from public,anon,authenticated;
create trigger vuk_priv_message_guard before insert on public.vuk_messages for each row execute function vuk_priv_private.message_guard();

-- Restrict protected definer functions BEFORE they read any private content.
do $$declare f text; src text; sig regprocedure; needle text; repl text;
begin
 foreach f in array array['vuk_post_private.add_comment(text,text,text,text)','vuk_post_private.change_comment(text,text,text)','vuk_post_private.track_view(text)','vuk_post_private.vote_poll(text,integer)'] loop
  sig:=f::regprocedure;src:=pg_get_functiondef(sig);
  needle:='from public.vuk_posts where id=p_post for update;';
  repl:='from public.vuk_posts where id=p_post and vuk_priv_private.post_visible(id)';
  if f like '%add_comment%' then repl:=repl||' and vuk_priv_private.permitted(handle,''comment'')';end if;
  repl:=repl||' for update;';
  if position(needle in src)=0 then raise exception 'Unexpected post RPC definition %',f;end if;
  execute replace(src,needle,repl);
 end loop;
end $$;
