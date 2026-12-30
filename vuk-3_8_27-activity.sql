-- VUK 3.8.27 — authenticated, durable, private in-app activity.
create schema if not exists vuk_activity_private;
revoke all on schema vuk_activity_private from public,anon,authenticated;
create table public.vuk_activity (
 id uuid primary key default gen_random_uuid(),
 recipient_user_id uuid not null references auth.users(id) on delete cascade,
 actor_handle text references public.vuk_users(handle) on update cascade on delete set null,
 kind text not null check (kind in ('like','repost','follow','comment','reply','badge_request','badge_approved','badge_rejected')),
 post_id text references public.vuk_posts(id) on delete cascade,
 request_id uuid references public.vuk_badge_requests(id) on delete cascade,
 source_key text not null,
 created_at timestamptz not null default now(),
 read_at timestamptz,
 unique(recipient_user_id,kind,source_key)
);
create index vuk_activity_recipient_recent on public.vuk_activity(recipient_user_id,created_at desc,id desc);
create index vuk_activity_recipient_unread on public.vuk_activity(recipient_user_id,created_at desc,id desc) where read_at is null;
create index vuk_activity_post_idx on public.vuk_activity(post_id);
create index vuk_activity_request_idx on public.vuk_activity(request_id);
create index vuk_activity_actor_idx on public.vuk_activity(actor_handle);
alter table public.vuk_activity enable row level security;
revoke all on public.vuk_activity from public,anon,authenticated;
grant select(id,actor_handle,kind,post_id,request_id,created_at,read_at),update(read_at) on public.vuk_activity to authenticated;
create policy activity_own_select on public.vuk_activity for select to authenticated
 using (recipient_user_id=(select auth.uid()));
create policy activity_own_read on public.vuk_activity for update to authenticated
 using (recipient_user_id=(select auth.uid())) with check (recipient_user_id=(select auth.uid()));

-- Only private triggers can issue activity; the authenticated actor must match
-- the protected profile binding. Do not expose recipient or proof to a client.
create function vuk_activity_private.post_engagement()
returns trigger language plpgsql security definer set search_path='' as $$
declare target uuid; actor uuid:=auth.uid();
begin
 if tg_op='DELETE' then
   delete from public.vuk_activity where post_id=old.post_id and kind=old.kind and actor_handle=old.handle;
   return old;
 end if;
 if actor is null or not public.vuk_owns_handle_38(new.handle) then return new; end if;
 select u.auth_user_id into target from public.vuk_posts p join public.vuk_users u on u.handle=p.handle where p.id=new.post_id;
 if target is not null and target<>actor then
  insert into public.vuk_activity(recipient_user_id,actor_handle,kind,post_id,source_key)
   values(target,new.handle,new.kind,new.post_id,jsonb_build_array(new.post_id,actor)::text) on conflict do nothing;
 end if;
 return new;
end $$;
revoke all on function vuk_activity_private.post_engagement() from public,anon,authenticated;
create trigger vuk_activity_engagement after insert or delete on public.vuk_post_engagement
 for each row execute function vuk_activity_private.post_engagement();

create function vuk_activity_private.followed()
returns trigger language plpgsql security definer set search_path='' as $$
declare target uuid; actor uuid:=auth.uid();
begin
 if tg_op='DELETE' then
  if not exists(select 1 from public.vuk_follows where follower_handle=old.follower_handle and following_handle=old.following_handle) then
   delete from public.vuk_activity a using public.vuk_users u
    where a.recipient_user_id=u.auth_user_id and u.handle=old.following_handle and a.kind='follow' and a.actor_handle=old.follower_handle;
  end if;
  return old;
 end if;
 if actor is null or not public.vuk_owns_handle_38(new.follower_handle) then return new; end if;
 select auth_user_id into target from public.vuk_users where handle=new.following_handle;
 if target is not null and target<>actor then
  insert into public.vuk_activity(recipient_user_id,actor_handle,kind,source_key)
   values(target,new.follower_handle,'follow',actor::text) on conflict do nothing;
 end if;
 return new;
end $$;
revoke all on function vuk_activity_private.followed() from public,anon,authenticated;
create trigger vuk_activity_follow after insert or delete on public.vuk_follows
 for each row execute function vuk_activity_private.followed();

-- Comments are currently stored as a JSON array on the original post. Detect
-- newly added IDs only; editing likes or re-saving a post must not notify again.
create function vuk_activity_private.comments_added()
returns trigger language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); target uuid; reply_target uuid; c jsonb; comment_handle text; comment_id text; reply_handle text;
begin
 if old.comments is not distinct from new.comments then return new; end if;
 if actor is null or old.handle is distinct from new.handle or jsonb_typeof(new.comments) is distinct from 'array' then return new; end if;
 select auth_user_id into target from public.vuk_users where handle=new.handle;
 for c in select x.value from jsonb_array_elements(new.comments) x where jsonb_typeof(x.value)='object' and not exists(
    select 1 from jsonb_array_elements(case when jsonb_typeof(old.comments)='array' then old.comments else '[]'::jsonb end) o
    where o.value->>'id'=x.value->>'id')
 loop
  comment_handle:=c->>'handle';comment_id:=c->>'id';reply_handle:=c->>'replyTo';
  if comment_id is null or char_length(comment_id)>100 or nullif(btrim(c->>'text'),'') is null or not coalesce(public.vuk_owns_handle_38(comment_handle),false) then continue; end if;
  if target is not null and target<>actor then
   insert into public.vuk_activity(recipient_user_id,actor_handle,kind,post_id,source_key)
    values(target,comment_handle,'comment',new.id,jsonb_build_array(new.id,comment_id,actor)::text) on conflict do nothing;
  end if;
  -- Notify a replied-to participant only if they had actually commented.
  if reply_handle is not null and exists(select 1 from jsonb_array_elements(case when jsonb_typeof(old.comments)='array' then old.comments else '[]'::jsonb end) o where o.value->>'handle'=reply_handle) then
   select auth_user_id into reply_target from public.vuk_users where handle=reply_handle;
   if reply_target is not null and reply_target<>actor and reply_target is distinct from target then
    insert into public.vuk_activity(recipient_user_id,actor_handle,kind,post_id,source_key)
     values(reply_target,comment_handle,'reply',new.id,jsonb_build_array(new.id,comment_id,actor)::text) on conflict do nothing;
   end if;
  end if;
 end loop;
 return new;
end $$;
revoke all on function vuk_activity_private.comments_added() from public,anon,authenticated;
create trigger vuk_activity_comments after update of comments on public.vuk_posts
 for each row execute function vuk_activity_private.comments_added();

-- Atomic, verified comment append: avoid the old whole-post upsert clobbering
-- concurrent comments. Use the caller's existing PostgREST/RLS privileges.
create function public.vuk_add_comment_3827(p_post text,p_handle text,p_text text,p_reply text default null)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare result jsonb; actor_name text; body text:=btrim(coalesce(p_text,'')); cid text:='c'||replace(pg_catalog.gen_random_uuid()::text,'-','');
begin
 if auth.uid() is null or not coalesce(public.vuk_owns_handle_38(p_handle),false) then raise exception 'VUK_COMMENT_OWNER'; end if;
 if char_length(body) not between 1 and 4000 then raise exception 'VUK_COMMENT_TEXT'; end if;
 select name into actor_name from public.vuk_users where handle=p_handle;
 update public.vuk_posts p set comments=(case when jsonb_typeof(p.comments)='array' then p.comments else '[]'::jsonb end)
  || jsonb_build_array(jsonb_build_object('id',cid,'author',coalesce(actor_name,p_handle),'handle',p_handle,'text',body,
   'replyTo',p_reply,'likedBy','[]'::jsonb,'likes',0))
 where p.id=p_post returning p.comments into result;
 if not found then raise exception 'VUK_COMMENT_POST'; end if;
 return result;
end $$;
revoke all on function public.vuk_add_comment_3827(text,text,text,text) from public,anon,authenticated;
grant execute on function public.vuk_add_comment_3827(text,text,text,text) to authenticated;

-- Notify current moderators of an application, and the applicant of decisions.
-- No document, explanation or private note is copied to the notification.
create function vuk_activity_private.badge_request()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='INSERT' then
  if auth.uid() is null or new.subject_user_id<>auth.uid() then return new; end if;
  insert into public.vuk_activity(recipient_user_id,actor_handle,kind,request_id,source_key)
   select a.user_id,new.handle,'badge_request',new.id,new.id::text from public.vuk_badge_admins a
    where a.user_id<>new.subject_user_id on conflict do nothing;
 elsif old.status='pending' and new.status in ('approved','rejected') and public.vuk_badge_can_moderate() then
  insert into public.vuk_activity(recipient_user_id,kind,request_id,source_key)
   values(new.subject_user_id,'badge_'||new.status,new.id,new.id::text) on conflict do nothing;
 end if;
 return new;
end $$;
revoke all on function vuk_activity_private.badge_request() from public,anon,authenticated;
create trigger vuk_activity_badge after insert or update of status on public.vuk_badge_requests
 for each row execute function vuk_activity_private.badge_request();
