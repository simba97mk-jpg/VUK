-- Distinct, server-managed identity badges.
create schema if not exists vuk_badge_private;
revoke all on schema vuk_badge_private from public,anon,authenticated;

create table public.vuk_badge_admins (
 user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.vuk_badge_admins enable row level security;
revoke all on table public.vuk_badge_admins from public,anon,authenticated;
grant select(user_id) on table public.vuk_badge_admins to authenticated;
create policy vuk_badge_admin_self on public.vuk_badge_admins for select to authenticated
 using (user_id=(select auth.uid()));

create function public.vuk_badge_can_moderate()
returns boolean language sql stable security invoker set search_path = ''
as $$
 select exists(select 1 from public.vuk_badge_admins a where a.user_id=(select auth.uid()));
$$;
revoke all on function public.vuk_badge_can_moderate() from public,anon,authenticated;
grant execute on function public.vuk_badge_can_moderate() to authenticated;

create table public.vuk_account_badges (
 handle text primary key references public.vuk_users(handle) on update cascade on delete cascade,
 kind text not null check (kind in ('admin','official')),
 subject_user_id uuid not null unique references auth.users(id) on delete cascade,
 granted_at timestamptz not null default now()
);
alter table public.vuk_account_badges enable row level security;
revoke all on table public.vuk_account_badges from public,anon,authenticated;
grant select(handle,kind) on table public.vuk_account_badges to authenticated;
grant insert(handle,kind),delete on table public.vuk_account_badges to authenticated;
create policy vuk_badges_public_read on public.vuk_account_badges for select to authenticated
 using ((select auth.uid()) is not null);
create policy vuk_badges_official_insert on public.vuk_account_badges for insert to authenticated
 with check (kind='official' and (select public.vuk_badge_can_moderate()));
create policy vuk_badges_official_delete on public.vuk_account_badges for delete to authenticated
 using (kind='official' and (select public.vuk_badge_can_moderate()));

-- Copy identity from the protected profile binding, never from the client.
create function vuk_badge_private.bind_subject()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
 select u.auth_user_id into new.subject_user_id
 from public.vuk_users u where u.handle=new.handle;
 if new.subject_user_id is null then raise exception 'VUK_BADGE_UNVERIFIED'; end if;
 if new.kind='admin' and not exists(select 1 from public.vuk_badge_admins a where a.user_id=new.subject_user_id) then
   raise exception 'VUK_BADGE_NOT_ADMIN';
 end if;
 return new;
end;
$$;
revoke all on function vuk_badge_private.bind_subject() from public,anon,authenticated;
create trigger vuk_account_badges_bind before insert on public.vuk_account_badges
 for each row execute function vuk_badge_private.bind_subject();

-- Reassignment by a privileged account invalidates any old badge rather than
-- transferring a verification to someone else's auth identity.
create function vuk_badge_private.remove_reassigned_badge()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
 if old.auth_user_id is distinct from new.auth_user_id then
   delete from public.vuk_account_badges
    where handle=new.handle and subject_user_id is distinct from new.auth_user_id;
 end if;
 return new;
end;
$$;
revoke all on function vuk_badge_private.remove_reassigned_badge() from public,anon,authenticated;
create trigger vuk_badges_profile_reassigned after update of auth_user_id on public.vuk_users
 for each row execute function vuk_badge_private.remove_reassigned_badge();

-- Seed only the already-verified project administrator who was previously
-- assigned the existing moderator role. Do not infer admin from a client nickname.
do $$
declare n integer;
begin
 insert into public.vuk_badge_admins(user_id)
 select u.auth_user_id from public.vuk_users u
 join public.vuk_music_moderators m on m.user_id=u.auth_user_id
 where lower(u.handle)='simba97mk';
 get diagnostics n = row_count;
 if n<>1 then raise exception 'Expected exactly one verified existing administrator';end if;
 insert into public.vuk_account_badges(handle,kind)
 select u.handle,'admin' from public.vuk_users u
 join public.vuk_badge_admins a on a.user_id=u.auth_user_id;
end
$$;

-- Story emoji reactions are delivered to the story author's private chat in
-- the same transaction. Legacy reactions remain unsent until explicitly tapped.
alter table public.vuk_story_reactions add column sent_to_chat_at timestamptz;
create function vuk_badge_private.deliver_story_reaction()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
 s public.vuk_stories%rowtype;
begin
 if (select auth.uid()) is null or not public.vuk_owns_handle_38(new.reactor_handle) then
   raise exception 'VUK_REACTION_OWNER';
 end if;
 if tg_op='UPDATE' then
   if new.story_id is distinct from old.story_id or new.reactor_handle is distinct from old.reactor_handle then
      raise exception 'VUK_REACTION_IDENTITY';
   end if;
   if new.emoji=old.emoji and old.sent_to_chat_at is not null then
      new.sent_to_chat_at=old.sent_to_chat_at;
      return new;
   end if;
 end if;
 if new.emoji not in ('❤️','🔥','😂','👍','😮','😢') then raise exception 'VUK_REACTION_EMOJI'; end if;
 select * into s from public.vuk_stories where id=new.story_id;
 if not found or lower(s.handle)=lower(new.reactor_handle)
    or not (s.expires_at>now() or exists(select 1 from public.vuk_story_highlights h where h.story_id=s.id and h.owner_handle=s.handle))
 then raise exception 'VUK_REACTION_STORY'; end if;
 if not exists(select 1 from public.vuk_users u where u.handle=s.handle) then
   raise exception 'VUK_REACTION_RECIPIENT';
 end if;
 insert into public.vuk_messages(id,sender_handle,receiver_handle,text,shared_post,is_read)
 values('m'||replace(pg_catalog.gen_random_uuid()::text,'-',''),new.reactor_handle,s.handle,new.emoji,
   jsonb_build_object('mediaType','story-reply','storyId',s.id,'author',coalesce(s.author,s.handle),
     'text',left(coalesce(nullif(btrim(s.caption),''),nullif(btrim(s.text_overlay->>'text'),''),'Сторіс'),140),'reaction',true),false);
 new.sent_to_chat_at=now();
 return new;
end;
$$;
revoke all on function vuk_badge_private.deliver_story_reaction() from public,anon,authenticated;
create trigger vuk_story_reactions_deliver_3825 before insert or update on public.vuk_story_reactions
 for each row execute function vuk_badge_private.deliver_story_reaction();
