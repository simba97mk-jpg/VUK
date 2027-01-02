-- VUK 3.10.0: personal chat settings, safe message edits, complete paginated history and private chat attachments.
alter table public.vuk_messages add column if not exists edited_at timestamptz;
create or replace function public.vuk_guard_message_update_v381() returns trigger language plpgsql set search_path='' as $$
begin
 if current_user not in ('anon','authenticated') then return new;end if;
 if new.id is distinct from old.id or new.sender_handle is distinct from old.sender_handle or new.receiver_handle is distinct from old.receiver_handle or new.created_at is distinct from old.created_at or new.edited_at is distinct from old.edited_at then
  raise exception 'Message identity and edit timestamp cannot change' using errcode='42501';
 end if;
 if new.text is distinct from old.text or new.shared_post is distinct from old.shared_post then
  if not public.vuk_owns_handle_ci(old.sender_handle) then raise exception 'Only the sender may edit or remove message content' using errcode='42501';end if;
  if new.text='Повідомлення видалено' and new.shared_post='{"mediaType":"deleted"}'::jsonb then
   new.edited_at:=null;
  elsif coalesce(old.shared_post->>'mediaType','text')='text' and not coalesce(old.shared_post ? 'forwardedFrom',false)
    and new.shared_post is not distinct from old.shared_post and length(btrim(new.text)) between 1 and 4000 then
   new.text:=btrim(new.text);new.edited_at:=clock_timestamp();
  else raise exception 'VUK_CHAT_EDIT: only original text messages may be edited' using errcode='42501';end if;
 end if;
 if new.is_read is distinct from old.is_read and (not public.vuk_owns_handle_ci(old.receiver_handle) or new.is_read is distinct from true) then
  raise exception 'Only the recipient may mark a message read' using errcode='42501';
 end if;
 return new;
end $$;
create or replace function vuk_priv_private.chat_edit_insert_310() returns trigger language plpgsql set search_path='' as $$
begin new.edited_at:=null;return new;end $$;
revoke all on function vuk_priv_private.chat_edit_insert_310() from public,anon,authenticated;
drop trigger if exists vuk_chat_edit_insert_310 on public.vuk_messages;
create trigger vuk_chat_edit_insert_310 before insert on public.vuk_messages for each row execute function vuk_priv_private.chat_edit_insert_310();

create table if not exists vuk_priv_private.chat_preferences_310(
 owner_id uuid not null references auth.users(id) on delete cascade,
 peer_id uuid not null references auth.users(id) on delete cascade,
 pinned_id text references public.vuk_messages(id) on delete set null,
 muted boolean not null default false,
 primary key(owner_id,peer_id),check(owner_id<>peer_id)
);
alter table vuk_priv_private.chat_preferences_310 enable row level security;
revoke all on vuk_priv_private.chat_preferences_310 from public,anon,authenticated;
create or replace function vuk_priv_private.chat_preferences_my_310() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();
begin
 if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('handle',u.handle,'muted',c.muted,'pinned_id',case when m.id is not null and coalesce(m.shared_post->>'mediaType','text') not in('reaction','deleted') then m.id else null end) order by lower(u.handle))
 from vuk_priv_private.chat_preferences_310 c join public.vuk_users u on u.auth_user_id=c.peer_id left join public.vuk_messages m on m.id=c.pinned_id
 where c.owner_id=a and (c.muted or c.pinned_id is not null)),'[]'::jsonb);
end $$;
create or replace function vuk_priv_private.chat_preferences_set_310(p_peer text,p_action text,p_id text default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); b uuid:=vuk_priv_private.id_for(p_peer); actor text:=vuk_priv_private.actor_handle();
begin
 if b is null or b=a then raise exception 'VUK_PRIV_TARGET';end if;
 if p_action not in('pin','unpin','mute','unmute') or p_action is null then raise exception 'VUK_CHAT_ACTION';end if;
 if p_action='pin' and not exists(select 1 from public.vuk_messages m where m.id=p_id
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
create or replace function public.vuk_chat_preferences_my_310() returns jsonb language sql stable set search_path='' as $$select vuk_priv_private.chat_preferences_my_310()$$;
create or replace function public.vuk_chat_preferences_set_310(p_peer text,p_action text,p_id text default null) returns jsonb language sql set search_path='' as $$select vuk_priv_private.chat_preferences_set_310(p_peer,p_action,p_id)$$;
revoke all on function vuk_priv_private.chat_preferences_my_310(),vuk_priv_private.chat_preferences_set_310(text,text,text),public.vuk_chat_preferences_my_310(),public.vuk_chat_preferences_set_310(text,text,text) from public,anon,authenticated;
grant execute on function vuk_priv_private.chat_preferences_my_310(),vuk_priv_private.chat_preferences_set_310(text,text,text),public.vuk_chat_preferences_my_310(),public.vuk_chat_preferences_set_310(text,text,text) to authenticated;

create index if not exists vuk_messages_pair_history_310 on public.vuk_messages(lower(sender_handle),lower(receiver_handle),created_at desc,id desc);
-- Invoker RPC: RLS remains active and the caller can only access a conversation they participate in.
create or replace function public.vuk_chat_history_310(p_peer text,p_mode text,p_query text default '',p_before timestamptz default null,p_before_id text default null,p_limit integer default 40)
returns setof public.vuk_messages language sql stable security invoker set search_path='' as $$
 select m.* from public.vuk_messages m where auth.uid() is not null
 and ((public.vuk_owns_handle_ci(m.sender_handle) and lower(m.receiver_handle)=lower(p_peer))
 or (public.vuk_owns_handle_ci(m.receiver_handle) and lower(m.sender_handle)=lower(p_peer)))
 and coalesce(m.shared_post->>'mediaType','text') not in ('reaction','deleted')
 and (p_before is null or (coalesce(m.created_at,'epoch'::timestamptz),m.id)<(p_before,coalesce(p_before_id,'')))
 and case p_mode
  when 'search' then length(btrim(coalesce(p_query,''))) between 1 and 200 and strpos(lower(coalesce(m.text,'')||' '||coalesce(m.shared_post->>'filename','')),lower(btrim(p_query)))>0
  when 'photos' then m.shared_post->>'mediaType'='photo'
  when 'videos' then m.shared_post->>'mediaType' in ('video','circle')
  when 'files' then m.shared_post->>'mediaType'='file'
  when 'voice' then m.shared_post->>'mediaType'='voice'
  when 'links' then m.text ~* 'https?://' or m.shared_post->>'mediaType'='post-link'
  when 'all' then true else false end
 order by coalesce(m.created_at,'epoch'::timestamptz) desc,m.id desc limit greatest(1,least(coalesce(p_limit,40),50))
$$;
revoke all on function public.vuk_chat_history_310(text,text,text,timestamptz,text,integer) from public,anon,authenticated;
grant execute on function public.vuk_chat_history_310(text,text,text,timestamptz,text,integer) to authenticated;

-- Chat attachments keep the existing private bucket. Access is authorized against
-- both the uploader's real Storage owner and the exact sender/recipient pair.
create or replace function vuk_priv_private.chat_attachment_read_310(object_path text,object_owner text)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();actor text:=vuk_priv_private.actor_handle();
begin
 if a is null or actor is null or object_owner is null or object_path is null or object_path not like 'chatfiles/'||object_owner||'/%' then return false;end if;
 return exists(select 1 from public.vuk_messages m join public.vuk_users u on lower(u.handle)=lower(m.sender_handle)
 where u.auth_user_id::text=object_owner and m.shared_post->>'mediaType' in ('photo','video','file')
 and vuk_priv_private.media_single_391(m.shared_post->>'url',object_path)
 and (lower(m.sender_handle)=lower(actor) or lower(m.receiver_handle)=lower(actor)));
end $$;
revoke all on function vuk_priv_private.chat_attachment_read_310(text,text) from public,anon,authenticated;
grant execute on function vuk_priv_private.chat_attachment_read_310(text,text) to authenticated;
drop policy if exists vuk_chat_attachment_read_310 on storage.objects;
create policy vuk_chat_attachment_read_310 on storage.objects for select to authenticated using (bucket_id='vuk_media' and vuk_priv_private.chat_attachment_read_310(name,owner_id));
