-- VUK 3.8.28: server-enforced authorship and narrow interaction endpoints.
-- Existing posts, media, counters, comments and polls are retained.
create schema if not exists vuk_post_private;
revoke all on schema vuk_post_private from public,anon,authenticated;
grant usage on schema vuk_post_private to authenticated;

create table vuk_post_private.owners (
 post_id text primary key references public.vuk_posts(id) on delete cascade,
 owner_id uuid references auth.users(id) on delete set null,
 author_handle text not null
);
alter table vuk_post_private.owners enable row level security;
create index vuk_post_owners_owner_idx on vuk_post_private.owners(owner_id);
revoke all on vuk_post_private.owners from public,anon,authenticated;
insert into vuk_post_private.owners(post_id,owner_id,author_handle)
 select p.id,u.auth_user_id,p.handle from public.vuk_posts p left join public.vuk_users u on u.handle=p.handle;

create function vuk_post_private.owns_post(p_post text)
returns boolean language sql stable security definer set search_path='' as $$
 select (select auth.uid()) is not null and exists(
  select 1 from vuk_post_private.owners o join public.vuk_users u on u.auth_user_id=o.owner_id and u.handle=o.author_handle
  where o.post_id=p_post and o.owner_id=(select auth.uid()));
$$;
revoke all on function vuk_post_private.owns_post(text) from public,anon,authenticated;
grant execute on function vuk_post_private.owns_post(text) to authenticated;

-- Server binds author identity; user-supplied counters/author name are never trusted.
create function vuk_post_private.prepare_post()
returns trigger language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); creator public.vuk_users%rowtype; opts jsonb;
begin
 if actor is not null then
  select * into creator from public.vuk_users u where u.handle=new.handle and u.auth_user_id=actor for share;
  if not found then raise exception 'VUK_POST_OWNER'; end if;
  if new.id !~ '^[A-Za-z0-9_-]{1,100}$' or new.type not in ('post','video') then raise exception 'VUK_POST_FORMAT'; end if;
  new.author:=coalesce(nullif(creator.name,''),creator.handle);
  new.city:=coalesce(nullif(creator.city,''),new.city);
  new.likes:=0;new.views:=0;new.comments:='[]'::jsonb;new.created_at:=now();
  if new.poll is not null then
   if jsonb_typeof(new.poll->'options') is distinct from 'array' then raise exception 'VUK_POLL_FORMAT';end if;
   if jsonb_array_length(new.poll->'options') not between 2 and 6 then raise exception 'VUK_POLL_FORMAT';end if;
   if exists(select 1 from jsonb_array_elements(new.poll->'options') e where nullif(btrim(e->>'text'),'') is null or char_length(e->>'text')>300) then raise exception 'VUK_POLL_FORMAT';end if;
   select jsonb_agg(jsonb_build_object('text',btrim(e.value->>'text'),'votes',0) order by e.ord) into opts from jsonb_array_elements(new.poll->'options') with ordinality e(value,ord);
   new.poll:=jsonb_build_object('options',opts,'votedIndex',null);
  end if;
 end if;
 return new;
end $$;
revoke all on function vuk_post_private.prepare_post() from public,anon,authenticated;
create trigger vuk_post_prepare_3828 before insert on public.vuk_posts for each row execute function vuk_post_private.prepare_post();
create function vuk_post_private.bind_post()
returns trigger language plpgsql security definer set search_path='' as $$
declare bound uuid;
begin
 select u.auth_user_id into bound from public.vuk_users u where u.handle=new.handle;
 if auth.uid() is not null and bound is distinct from auth.uid() then raise exception 'VUK_POST_OWNER';end if;
 insert into vuk_post_private.owners(post_id,owner_id,author_handle) values(new.id,bound,new.handle);
 return new;
end $$;
revoke all on function vuk_post_private.bind_post() from public,anon,authenticated;
create trigger vuk_post_bind_3828 after insert on public.vuk_posts for each row execute function vuk_post_private.bind_post();

-- Keep public posts visible to signed-in users; no anonymous table access.
-- Separate permissions for content fields and server-maintained counters.
drop policy if exists vuk_posts_all on public.vuk_posts;
alter table public.vuk_posts enable row level security;
revoke all on public.vuk_posts from public,anon,authenticated;
grant select,delete on public.vuk_posts to authenticated;
grant insert(id,type,author,handle,city,region,color,grad,music,text,image,poll) on public.vuk_posts to authenticated;
grant update(text,region,image,music) on public.vuk_posts to authenticated;
create policy vuk_posts_read_3828 on public.vuk_posts for select to authenticated using ((select auth.uid()) is not null);
create policy vuk_posts_insert_3828 on public.vuk_posts for insert to authenticated with check (public.vuk_owns_handle_38(handle));
create policy vuk_posts_update_3828 on public.vuk_posts for update to authenticated
 using (vuk_post_private.owns_post(id) or (select public.vuk_badge_can_moderate()))
 with check (vuk_post_private.owns_post(id) or (select public.vuk_badge_can_moderate()));
create policy vuk_posts_delete_3828 on public.vuk_posts for delete to authenticated
 using (vuk_post_private.owns_post(id) or (select public.vuk_badge_can_moderate()));

-- For an idempotent retry of a publication, verify the authentic author.
create function public.vuk_post_is_mine_3828(p_post text)
returns boolean language sql stable security invoker set search_path='' as $$
 select vuk_post_private.owns_post(p_post)
$$;
revoke all on function public.vuk_post_is_mine_3828(text) from public,anon,authenticated;
grant execute on function public.vuk_post_is_mine_3828(text) to authenticated;

-- Comment ownership follows the original Auth identity, not a reused nickname.
create table vuk_post_private.comment_owners(
 post_id text not null references public.vuk_posts(id) on delete cascade,
 comment_id text not null,
 owner_id uuid references auth.users(id) on delete set null,
 primary key(post_id,comment_id)
);
alter table vuk_post_private.comment_owners enable row level security;
create index vuk_comment_owners_owner_idx on vuk_post_private.comment_owners(owner_id);
revoke all on vuk_post_private.comment_owners from public,anon,authenticated;
insert into vuk_post_private.comment_owners(post_id,comment_id,owner_id)
 select p.id,c.value->>'id',u.auth_user_id from public.vuk_posts p
 cross join lateral jsonb_array_elements(case when jsonb_typeof(p.comments)='array' then p.comments else '[]'::jsonb end) c
 left join public.vuk_users u on u.handle=c.value->>'handle'
 where nullif(c.value->>'id','') is not null on conflict do nothing;

-- Privileged operations confined to private schema. Each call authenticates the
-- actor, locks the target row, validates the operation, and touches only its field.
create function vuk_post_private.add_comment(p_post text,p_handle text,p_text text,p_reply text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); actor_name text; result jsonb; body text:=btrim(coalesce(p_text,'')); cid text:='c'||replace(pg_catalog.gen_random_uuid()::text,'-',''); items jsonb; reply_handle text;
begin
 if actor is null or not coalesce(public.vuk_owns_handle_38(p_handle),false) then raise exception 'VUK_COMMENT_OWNER';end if;
 if char_length(body) not between 1 and 4000 then raise exception 'VUK_COMMENT_TEXT';end if;
 select name into actor_name from public.vuk_users where handle=p_handle and auth_user_id=actor;
 select case when jsonb_typeof(comments)='array' then comments else '[]'::jsonb end into items from public.vuk_posts where id=p_post for update;
 if not found then raise exception 'VUK_COMMENT_POST';end if;
 if p_reply is not null then
  select c.value->>'handle' into reply_handle from jsonb_array_elements(items) c where c.value->>'handle'=p_reply limit 1;
 end if;
 insert into vuk_post_private.comment_owners(post_id,comment_id,owner_id) values(p_post,cid,actor);
 update public.vuk_posts set comments=items||jsonb_build_array(jsonb_build_object('id',cid,'author',coalesce(actor_name,p_handle),'handle',p_handle,'text',body,'replyTo',reply_handle,'likedBy','[]'::jsonb,'likes',0)) where id=p_post returning comments into result;
 return result;
end $$;
revoke all on function vuk_post_private.add_comment(text,text,text,text) from public,anon,authenticated;
grant execute on function vuk_post_private.add_comment(text,text,text,text) to authenticated;
-- Retain the 3.8.27 API so sending a comment remains available during rollout.
create or replace function public.vuk_add_comment_3827(p_post text,p_handle text,p_text text,p_reply text default null)
returns jsonb language sql security invoker set search_path='' as $$
 select vuk_post_private.add_comment(p_post,p_handle,p_text,p_reply)
$$;
revoke all on function public.vuk_add_comment_3827(text,text,text,text) from public,anon,authenticated;
grant execute on function public.vuk_add_comment_3827(text,text,text,text) to authenticated;

create function vuk_post_private.change_comment(p_post text,p_comment text,p_action text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); actor_handle text; items jsonb; target jsonb; liked jsonb; new_target jsonb; result jsonb;
begin
 select handle into actor_handle from public.vuk_users where auth_user_id=actor;
 if actor is null or actor_handle is null then raise exception 'VUK_COMMENT_AUTH';end if;
 if p_action is null or p_action not in ('like','delete') then raise exception 'VUK_COMMENT_ACTION';end if;
 select case when jsonb_typeof(comments)='array' then comments else '[]'::jsonb end into items from public.vuk_posts where id=p_post for update;
 if not found then raise exception 'VUK_COMMENT_POST';end if;
 select c.value into target from jsonb_array_elements(items) c where c.value->>'id'=p_comment limit 1;
 if target is null then raise exception 'VUK_COMMENT_MISSING';end if;
 if p_action='delete' then
   if not (public.vuk_badge_can_moderate() or vuk_post_private.owns_post(p_post) or exists(select 1 from vuk_post_private.comment_owners where post_id=p_post and comment_id=p_comment and owner_id=actor)) then
    raise exception 'VUK_COMMENT_PERMISSION';end if;
   select coalesce(jsonb_agg(c.value order by c.ord),'[]'::jsonb) into result from jsonb_array_elements(items) with ordinality c(value,ord) where c.value->>'id' is distinct from p_comment;
   delete from vuk_post_private.comment_owners where post_id=p_post and comment_id=p_comment;
 else
   liked:=case when jsonb_typeof(target->'likedBy')='array' then target->'likedBy' else '[]'::jsonb end;
   if exists(select 1 from jsonb_array_elements_text(liked) l(h) where lower(l.h)=lower(actor_handle)) then
    select coalesce(jsonb_agg(l.value),'[]'::jsonb) into liked from jsonb_array_elements(liked) l where lower(l.value #>> '{}') is distinct from lower(actor_handle);
   else liked:=liked||jsonb_build_array(actor_handle);end if;
   new_target:=target||jsonb_build_object('likedBy',liked,'likes',jsonb_array_length(liked));
   select coalesce(jsonb_agg(case when c.value->>'id'=p_comment then new_target else c.value end order by c.ord),'[]'::jsonb) into result from jsonb_array_elements(items) with ordinality c(value,ord);
 end if;
 update public.vuk_posts set comments=result where id=p_post;
 return result;
end $$;
revoke all on function vuk_post_private.change_comment(text,text,text) from public,anon,authenticated;
grant execute on function vuk_post_private.change_comment(text,text,text) to authenticated;
create function public.vuk_change_comment_3828(p_post text,p_comment text,p_action text)
returns jsonb language sql security invoker set search_path='' as $$
 select vuk_post_private.change_comment(p_post,p_comment,p_action)
$$;
revoke all on function public.vuk_change_comment_3828(text,text,text) from public,anon,authenticated;
grant execute on function public.vuk_change_comment_3828(text,text,text) to authenticated;

-- Count a view once per authenticated person and UTC day, without accepting
-- an arbitrary count from a caller. Preserve earlier aggregate view totals.
create table vuk_post_private.daily_views(
 post_id text not null references public.vuk_posts(id) on delete cascade,
 viewer_id uuid not null references auth.users(id) on delete cascade,
 viewed_on date not null,
 primary key(post_id,viewer_id,viewed_on)
);
alter table vuk_post_private.daily_views enable row level security;
create index vuk_post_daily_views_viewer_idx on vuk_post_private.daily_views(viewer_id);
revoke all on vuk_post_private.daily_views from public,anon,authenticated;
create function vuk_post_private.track_view(p_post text)
returns integer language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); previous integer; n integer;
begin
 if actor is null or not exists(select 1 from public.vuk_users where auth_user_id=actor) then raise exception 'VUK_VIEW_AUTH';end if;
 select coalesce(views,0) into previous from public.vuk_posts where id=p_post for update;
 if not found then raise exception 'VUK_VIEW_POST';end if;
 insert into vuk_post_private.daily_views(post_id,viewer_id,viewed_on) values(p_post,actor,(now() at time zone 'UTC')::date) on conflict do nothing;
 get diagnostics n=row_count;
 if n=1 then update public.vuk_posts set views=least(greatest(previous,0)::bigint+1,2147483647)::integer where id=p_post returning views into previous;end if;
 return previous;
end $$;
revoke all on function vuk_post_private.track_view(text) from public,anon,authenticated;
grant execute on function vuk_post_private.track_view(text) to authenticated;
create function public.vuk_track_view_3828(p_post text)
returns integer language sql security invoker set search_path='' as $$
 select vuk_post_private.track_view(p_post)
$$;
revoke all on function public.vuk_track_view_3828(text) from public,anon,authenticated;
grant execute on function public.vuk_track_view_3828(text) to authenticated;

-- One authenticated vote per person per poll. Never store the current voter's
-- choice in the public aggregate poll record.
create table vuk_post_private.poll_votes(
 post_id text not null references public.vuk_posts(id) on delete cascade,
 voter_id uuid not null references auth.users(id) on delete cascade,
 choice integer not null check(choice between 0 and 5),
 primary key(post_id,voter_id)
);
alter table vuk_post_private.poll_votes enable row level security;
create index vuk_post_poll_votes_voter_idx on vuk_post_private.poll_votes(voter_id);
revoke all on vuk_post_private.poll_votes from public,anon,authenticated;
create function vuk_post_private.vote_poll(p_post text,p_choice integer)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); saved jsonb; opts jsonb; choice_now integer; n integer; new_votes integer;
begin
 if actor is null or not exists(select 1 from public.vuk_users where auth_user_id=actor) then raise exception 'VUK_POLL_AUTH';end if;
 select poll into saved from public.vuk_posts where id=p_post for update;
 if not found or jsonb_typeof(saved->'options') is distinct from 'array' then raise exception 'VUK_POLL_MISSING';end if;
 if p_choice is null or p_choice<0 or p_choice>=jsonb_array_length(saved->'options') or p_choice>5 then raise exception 'VUK_POLL_CHOICE';end if;
 insert into vuk_post_private.poll_votes(post_id,voter_id,choice) values(p_post,actor,p_choice) on conflict do nothing;
 get diagnostics n=row_count;
 select choice into choice_now from vuk_post_private.poll_votes where post_id=p_post and voter_id=actor;
 if n=1 then
  opts:=saved->'options';
  new_votes:=least(greatest(coalesce((opts->p_choice->>'votes')::bigint,0),0)+1,2147483647)::integer;
  opts:=jsonb_set(opts,array[p_choice::text,'votes'],to_jsonb(new_votes),true);
  saved:=jsonb_build_object('options',opts,'votedIndex',null);
  update public.vuk_posts set poll=saved where id=p_post;
 end if;
 return saved||jsonb_build_object('votedIndex',choice_now);
end $$;
revoke all on function vuk_post_private.vote_poll(text,integer) from public,anon,authenticated;
grant execute on function vuk_post_private.vote_poll(text,integer) to authenticated;
create function public.vuk_vote_poll_3828(p_post text,p_choice integer)
returns jsonb language sql security invoker set search_path='' as $$
 select vuk_post_private.vote_poll(p_post,p_choice)
$$;
revoke all on function public.vuk_vote_poll_3828(text,integer) from public,anon,authenticated;
grant execute on function public.vuk_vote_poll_3828(text,integer) to authenticated;
create function vuk_post_private.my_poll_votes(p_ids text[])
returns table(post_id text,choice integer) language sql stable security definer set search_path='' as $$
 select v.post_id,v.choice from vuk_post_private.poll_votes v where v.voter_id=(select auth.uid()) and cardinality(p_ids) between 1 and 100 and v.post_id=any(p_ids)
$$;
revoke all on function vuk_post_private.my_poll_votes(text[]) from public,anon,authenticated;
grant execute on function vuk_post_private.my_poll_votes(text[]) to authenticated;
create function public.vuk_my_poll_votes_3828(p_ids text[])
returns table(post_id text,choice integer) language sql stable security invoker set search_path='' as $$
 select * from vuk_post_private.my_poll_votes(p_ids)
$$;
revoke all on function public.vuk_my_poll_votes_3828(text[]) from public,anon,authenticated;
grant execute on function public.vuk_my_poll_votes_3828(text[]) to authenticated;

-- Existing media stays publicly readable and cannot be overwritten or removed
-- by another user. Only signed-in accounts may upload new objects.
drop policy if exists "Allow public upload 15m4fw1_0" on storage.objects;
create policy vuk_media_auth_upload_3828 on storage.objects for insert to authenticated
 with check (bucket_id='vuk_media' and (select auth.uid()) is not null);
