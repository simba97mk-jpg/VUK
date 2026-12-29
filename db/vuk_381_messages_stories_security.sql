
-- Restrict access without deleting or rewriting existing data.
create function public.vuk_owns_handle_ci(p_handle text) returns boolean
language sql stable security invoker set search_path='' as $$
 select exists (
  select 1 from public.vuk_users u
  where lower(u.handle)=lower(p_handle) and public.vuk_owns_handle_38(u.handle)
 );
$$;
revoke all on function public.vuk_owns_handle_ci(text) from public, anon, authenticated;
grant execute on function public.vuk_owns_handle_ci(text) to authenticated;

-- Messages: only conversation participants, with field-level protection.
revoke all on table public.vuk_messages from public, anon, authenticated;
revoke all (id,sender_handle,receiver_handle,text,shared_post,created_at,is_read) on public.vuk_messages from public, anon, authenticated;
alter table public.vuk_messages enable row level security;
grant select, insert, delete on public.vuk_messages to authenticated;
grant update(text,shared_post,is_read) on public.vuk_messages to authenticated;
create policy vuk_messages_read_v381 on public.vuk_messages for select to authenticated
using (public.vuk_owns_handle_ci(sender_handle) or public.vuk_owns_handle_ci(receiver_handle));
create policy vuk_messages_insert_v381 on public.vuk_messages for insert to authenticated
with check (public.vuk_owns_handle_ci(sender_handle) and exists(select 1 from public.vuk_users u where lower(u.handle)=lower(receiver_handle)));
create policy vuk_messages_update_v381 on public.vuk_messages for update to authenticated
using (public.vuk_owns_handle_ci(sender_handle) or public.vuk_owns_handle_ci(receiver_handle))
with check (public.vuk_owns_handle_ci(sender_handle) or public.vuk_owns_handle_ci(receiver_handle));
create policy vuk_messages_delete_v381 on public.vuk_messages for delete to authenticated
using (public.vuk_owns_handle_ci(sender_handle) or public.vuk_owns_handle_ci(receiver_handle));

create function public.vuk_guard_message_update_v381() returns trigger
language plpgsql security invoker set search_path='' as $$
begin
 if current_user not in ('anon','authenticated') then return new; end if;
 if new.id is distinct from old.id or new.sender_handle is distinct from old.sender_handle or new.receiver_handle is distinct from old.receiver_handle or new.created_at is distinct from old.created_at then
  raise exception 'Message identity cannot change' using errcode='42501';
 end if;
 if new.text is distinct from old.text or new.shared_post is distinct from old.shared_post then
  if not public.vuk_owns_handle_ci(old.sender_handle) or new.text is distinct from 'Повідомлення видалено' or new.shared_post is distinct from '{"mediaType":"deleted"}'::jsonb then
   raise exception 'Only the sender may remove the message content' using errcode='42501';
  end if;
 end if;
 if new.is_read is distinct from old.is_read and (not public.vuk_owns_handle_ci(old.receiver_handle) or new.is_read is distinct from true) then
  raise exception 'Only the recipient may mark a message read' using errcode='42501';
 end if;
 return new;
end $$;
revoke all on function public.vuk_guard_message_update_v381() from public, anon, authenticated;
create trigger vuk_guard_message_update_v381 before update on public.vuk_messages
for each row execute function public.vuk_guard_message_update_v381();

-- Stories: replace permissive policies and restore only necessary grants.
drop policy "Anyone can delete stories" on public.vuk_stories;
drop policy "Anyone can insert stories" on public.vuk_stories;
drop policy "Anyone can read stories" on public.vuk_stories;
drop policy "Anyone can update stories" on public.vuk_stories;
revoke all on table public.vuk_stories from public, anon, authenticated;
revoke all (id,handle,author,media_url,media_type,caption,viewers,created_at,expires_at) on public.vuk_stories from public, anon, authenticated;
alter table public.vuk_stories enable row level security;
grant select, insert, delete on public.vuk_stories to authenticated;
grant update(viewers) on public.vuk_stories to authenticated;
create policy vuk_stories_read_v381 on public.vuk_stories for select to authenticated
using (expires_at > now() or public.vuk_owns_handle_ci(handle));
create policy vuk_stories_insert_v381 on public.vuk_stories for insert to authenticated
with check (public.vuk_owns_handle_ci(handle) and viewers='[]'::jsonb and expires_at > now() and expires_at <= now()+interval '24 hours 5 minutes');
create policy vuk_stories_delete_v381 on public.vuk_stories for delete to authenticated
using (public.vuk_owns_handle_ci(handle));
create policy vuk_stories_view_v381 on public.vuk_stories for update to authenticated
using (expires_at > now() and exists(select 1 from public.vuk_users u where public.vuk_owns_handle_38(u.handle)))
with check (expires_at > now() and exists(select 1 from public.vuk_users u where public.vuk_owns_handle_38(u.handle)));
create function public.vuk_guard_story_view_v381() returns trigger
language plpgsql security invoker set search_path='' as $$
declare viewer text; prior jsonb;
begin
 if current_user not in ('anon','authenticated') then return new; end if;
 select u.handle into viewer from public.vuk_users u where public.vuk_owns_handle_38(u.handle);
 if viewer is null then raise exception 'Profile required' using errcode='42501'; end if;
 if lower(viewer)=lower(old.handle) then return old; end if;
 prior := case when jsonb_typeof(old.viewers)='array' then old.viewers else '[]'::jsonb end;
 if not exists(select 1 from jsonb_array_elements_text(prior) v where lower(v)=lower(viewer)) then prior:=prior||jsonb_build_array(viewer); end if;
 new.viewers:=prior;
 return new;
end $$;
revoke all on function public.vuk_guard_story_view_v381() from public, anon, authenticated;
create trigger vuk_guard_story_view_v381 before update of viewers on public.vuk_stories
for each row execute function public.vuk_guard_story_view_v381();
