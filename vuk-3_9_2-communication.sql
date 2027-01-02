-- VUK 3.9.2: account-scoped communication preferences, private reads, expiring typing and mute lists.
create table if not exists vuk_priv_private.comm_settings_392 (
 user_id uuid primary key references auth.users(id) on delete cascade,
 show_online boolean not null default true,
 receipts boolean not null default true,
 typing boolean not null default false,
 mentions text not null default 'all' check(mentions in ('all','followers','following','nobody')),
 filter_comments boolean not null default false,
 words text[] not null default '{}'::text[] check(cardinality(words)<=30)
);
create table if not exists vuk_priv_private.comm_mutes_392(
 owner_id uuid not null references auth.users(id) on delete cascade,
 target_id uuid not null references auth.users(id) on delete cascade,
 posts boolean not null default false,
 stories boolean not null default false,
 primary key(owner_id,target_id),check(owner_id<>target_id)
);
create table if not exists vuk_priv_private.comm_reads_392(
 message_id text primary key references public.vuk_messages(id) on delete cascade,
 reader_id uuid not null references auth.users(id) on delete cascade,
 published boolean not null,
 read_at timestamptz not null default now()
);
create index if not exists comm_reads_reader_392 on vuk_priv_private.comm_reads_392(reader_id,message_id);
create table if not exists vuk_priv_private.comm_typing_392(
 actor_id uuid primary key references auth.users(id) on delete cascade,
 peer_id uuid not null references auth.users(id) on delete cascade,
 expires_at timestamptz not null,
 check(actor_id<>peer_id)
);
alter table vuk_priv_private.comm_settings_392 enable row level security;
alter table vuk_priv_private.comm_mutes_392 enable row level security;
alter table vuk_priv_private.comm_reads_392 enable row level security;
alter table vuk_priv_private.comm_typing_392 enable row level security;
revoke all on vuk_priv_private.comm_settings_392,vuk_priv_private.comm_mutes_392,vuk_priv_private.comm_reads_392,vuk_priv_private.comm_typing_392 from public,anon,authenticated;

create or replace function vuk_priv_private.comm_my_392() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid(); d jsonb;
begin
 if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 select jsonb_build_object('show_online',coalesce(c.show_online,u.show_online,true),'receipts',coalesce(c.receipts,true),'typing',coalesce(c.typing,false),
 'mentions',coalesce(c.mentions,'all'),'filter_comments',coalesce(c.filter_comments,false),'words',coalesce(to_jsonb(c.words),'[]'::jsonb)) into d
 from public.vuk_users u left join vuk_priv_private.comm_settings_392 c on c.user_id=u.auth_user_id where u.auth_user_id=a;
 return d||jsonb_build_object('muted',coalesce((select jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name,'posts',m.posts,'stories',m.stories) order by lower(u.handle))
 from vuk_priv_private.comm_mutes_392 m join public.vuk_users u on u.auth_user_id=m.target_id where m.owner_id=a and (m.posts or m.stories)),'[]'::jsonb));
end $$;
create or replace function vuk_priv_private.comm_save_392(p_online boolean,p_receipts boolean,p_typing boolean,p_mentions text,p_filter boolean,p_words text[])
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); w text[];
begin
 if p_online is null or p_receipts is null or p_typing is null or p_filter is null or p_mentions is null or p_mentions not in ('all','followers','following','nobody') or p_words is null or cardinality(p_words)>30 then raise exception 'VUK_COMM_FORMAT';end if;
 if exists(select 1 from unnest(p_words) x where x is null or length(btrim(x)) not between 1 and 40) then raise exception 'VUK_COMM_WORDS';end if;
 select coalesce(array_agg(distinct lower(btrim(x))), '{}'::text[]) into w from unnest(p_words) x;
 insert into vuk_priv_private.comm_settings_392(user_id,show_online,receipts,typing,mentions,filter_comments,words)
 values(a,p_online,p_receipts,p_typing,p_mentions,p_filter,w)
 on conflict(user_id) do update set show_online=excluded.show_online,receipts=excluded.receipts,typing=excluded.typing,mentions=excluded.mentions,filter_comments=excluded.filter_comments,words=excluded.words;
 update public.vuk_users set show_online=p_online,last_seen_at=case when p_online then last_seen_at else null end where auth_user_id=a;
 if not p_typing then delete from vuk_priv_private.comm_typing_392 where actor_id=a;end if;
 return vuk_priv_private.comm_my_392();
end $$;
-- Once the new account setting is saved, legacy device-local toggles cannot
-- accidentally turn on the presence flag or restore an old timestamp.
create or replace function vuk_priv_private.comm_presence_guard_392()
returns trigger language plpgsql security definer set search_path='' as $$
declare wanted boolean;
begin
 if new.auth_user_id is not null then
  select show_online into wanted from vuk_priv_private.comm_settings_392 where user_id=new.auth_user_id;
  if found then new.show_online:=wanted;end if;
 end if;
 if not coalesce(new.show_online,true) then new.last_seen_at:=null;end if;
 return new;
end $$;
drop trigger if exists vuk_comm_presence_guard_392 on public.vuk_users;
create trigger vuk_comm_presence_guard_392 before insert or update of show_online,last_seen_at,auth_user_id on public.vuk_users for each row execute function vuk_priv_private.comm_presence_guard_392();
update public.vuk_users set last_seen_at=null where show_online=false and last_seen_at is not null;
create or replace function vuk_priv_private.comm_heartbeat_392() returns boolean language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); v boolean;
begin
 if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 select coalesce(c.show_online,u.show_online,true) into v from public.vuk_users u left join vuk_priv_private.comm_settings_392 c on c.user_id=a where u.auth_user_id=a;
 if v then update public.vuk_users set last_seen_at=clock_timestamp() where auth_user_id=a and (last_seen_at is null or last_seen_at<now()-interval '20 seconds');end if;
 return v;
end $$;
create or replace function vuk_priv_private.comm_mute_392(p_handle text,p_posts boolean,p_stories boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); b uuid:=vuk_priv_private.id_for(p_handle);
begin
 if b is null or b=a then raise exception 'VUK_PRIV_TARGET';end if;
 if p_posts is null or p_stories is null then raise exception 'VUK_COMM_FORMAT';end if;
 if not p_posts and not p_stories then delete from vuk_priv_private.comm_mutes_392 where owner_id=a and target_id=b;
 else
  if not exists(select 1 from vuk_priv_private.comm_mutes_392 where owner_id=a and target_id=b) and (select count(*) from vuk_priv_private.comm_mutes_392 where owner_id=a)>=500 then raise exception 'VUK_PRIV_LIMIT';end if;
  insert into vuk_priv_private.comm_mutes_392(owner_id,target_id,posts,stories) values(a,b,p_posts,p_stories)
  on conflict(owner_id,target_id) do update set posts=excluded.posts,stories=excluded.stories;
 end if;
 return vuk_priv_private.comm_my_392();
end $$;

-- The existing message UPDATE guard still checks identity and prevents senders from marking reads.
-- A hidden receipt is recorded privately and the UPDATE on the shared message is skipped,
-- so Postgres Changes does not leak a read event. Enabling receipts later never publishes old hidden reads.
create or replace function vuk_priv_private.comm_receipt_guard_392()
returns trigger language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); enabled boolean; published_now boolean;
begin
 if new.is_read is not true or old.is_read is true or a is null or not public.vuk_owns_handle_ci(old.receiver_handle)
 or coalesce(old.shared_post->>'mediaType','') in ('reaction','deleted') then return new;end if;
 select coalesce((select receipts from vuk_priv_private.comm_settings_392 where user_id=a),true) into enabled;
 insert into vuk_priv_private.comm_reads_392(message_id,reader_id,published) values(old.id,a,enabled)
 on conflict(message_id) do nothing;
 select published into published_now from vuk_priv_private.comm_reads_392 where message_id=old.id and reader_id=a;
 if not coalesce(published_now,false) then return null;end if;
 return new;
end $$;
drop trigger if exists vuk_z_comm_receipt_guard_392 on public.vuk_messages;
create trigger vuk_z_comm_receipt_guard_392 before update of is_read on public.vuk_messages for each row execute function vuk_priv_private.comm_receipt_guard_392();
create or replace function vuk_priv_private.comm_read_ids_392(p_ids text[]) returns text[] language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid(); result text[];
begin
 if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 if p_ids is null or cardinality(p_ids)>500 then raise exception 'VUK_COMM_FORMAT';end if;
 select coalesce(array_agg(message_id),'{}'::text[]) into result from vuk_priv_private.comm_reads_392
 where reader_id=a and message_id=any(p_ids);
 return result;
end $$;

-- One short-lived row per sender, readable only through a recipient-scoped RPC.
create or replace function vuk_priv_private.comm_typing_set_392(p_handle text,p_active boolean) returns boolean language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); b uuid:=vuk_priv_private.id_for(p_handle); actor text:=vuk_priv_private.actor_handle();
begin
 if a is null or actor is null then raise exception 'VUK_PRIV_AUTH';end if;
 if not coalesce(p_active,false) then delete from vuk_priv_private.comm_typing_392 where actor_id=a and (b is null or peer_id=b);return false;end if;
 if b is null or b=a or not coalesce((select typing from vuk_priv_private.comm_settings_392 where user_id=a),false)
 or not vuk_priv_private.permitted(p_handle,'message') or vuk_mod_private.restricted() then return false;end if;
 insert into vuk_priv_private.comm_typing_392(actor_id,peer_id,expires_at) values(a,b,now()+interval '7 seconds')
 on conflict(actor_id) do update set peer_id=excluded.peer_id,expires_at=excluded.expires_at;
 return true;
end $$;
create or replace function vuk_priv_private.comm_typing_get_392(p_handle text) returns boolean language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid(); b uuid:=vuk_priv_private.id_for(p_handle);
begin
 if a is null or vuk_priv_private.actor_handle() is null then raise exception 'VUK_PRIV_AUTH';end if;
 if b is null or not vuk_priv_private.profile_visible(p_handle) then return false;end if;
 return exists(select 1 from vuk_priv_private.comm_typing_392 t join vuk_priv_private.comm_settings_392 c on c.user_id=t.actor_id
 where t.actor_id=b and t.peer_id=a and t.expires_at>now() and c.typing);
end $$;

-- @nickname in a post/Reel is a mention (not a notification or an image tag).
-- Existing mentions are retained when an unrelated edit is made.
create or replace function vuk_priv_private.comm_mentions_392(body text)
returns setof text language sql immutable set search_path='' as $$
 select distinct lower(m[2]) from regexp_matches(coalesce(body,''),'(^|[^[:alnum:]_@.])@([A-Za-z0-9_]{3,20})(?![A-Za-z0-9_])','g') m
$$;
create or replace function vuk_priv_private.comm_mention_guard_392() returns trigger language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); actor text:=vuk_priv_private.actor_handle(); h text; target uuid; rule text; target_handle text;
begin
 if a is null or actor is null then return new;end if;
 if tg_op='UPDATE' and new.text is not distinct from old.text then return new;end if;
 for h in select * from vuk_priv_private.comm_mentions_392(new.text) loop
  if tg_op='UPDATE' and exists(select 1 from vuk_priv_private.comm_mentions_392(old.text) x where x=h) then continue;end if;
  select auth_user_id,handle into target,target_handle from public.vuk_users where lower(handle)=h limit 1;
  if not found or target is null or target=a then continue;end if;
  select coalesce((select mentions from vuk_priv_private.comm_settings_392 where user_id=target),'all') into rule;
  if not vuk_priv_private.profile_visible(target_handle) or rule='nobody'
   or (rule='followers' and not vuk_priv_private.follows(actor,target_handle))
   or (rule='following' and not vuk_priv_private.follows(target_handle,actor))
  then raise exception 'VUK_COMM_MENTION: @%',h;end if;
 end loop;
 return new;
end $$;
drop trigger if exists vuk_comm_mention_guard_392 on public.vuk_posts;
create trigger vuk_comm_mention_guard_392 before insert or update of text on public.vuk_posts for each row execute function vuk_priv_private.comm_mention_guard_392();

create or replace function public.vuk_comm_my_392() returns jsonb language sql stable set search_path='' as $$select vuk_priv_private.comm_my_392()$$;
create or replace function public.vuk_comm_save_392(p_online boolean,p_receipts boolean,p_typing boolean,p_mentions text,p_filter boolean,p_words text[]) returns jsonb language sql set search_path='' as $$select vuk_priv_private.comm_save_392(p_online,p_receipts,p_typing,p_mentions,p_filter,p_words)$$;
create or replace function public.vuk_comm_heartbeat_392() returns boolean language sql set search_path='' as $$select vuk_priv_private.comm_heartbeat_392()$$;
create or replace function public.vuk_comm_mute_392(p_handle text,p_posts boolean,p_stories boolean) returns jsonb language sql set search_path='' as $$select vuk_priv_private.comm_mute_392(p_handle,p_posts,p_stories)$$;
create or replace function public.vuk_comm_read_ids_392(p_ids text[]) returns text[] language sql stable set search_path='' as $$select vuk_priv_private.comm_read_ids_392(p_ids)$$;
create or replace function public.vuk_comm_typing_set_392(p_handle text,p_active boolean) returns boolean language sql set search_path='' as $$select vuk_priv_private.comm_typing_set_392(p_handle,p_active)$$;
create or replace function public.vuk_comm_typing_get_392(p_handle text) returns boolean language sql stable set search_path='' as $$select vuk_priv_private.comm_typing_get_392(p_handle)$$;
-- Only the narrow authenticated wrappers and their private implementations are executable.
do $$ declare f record;begin
 for f in select p.oid::regprocedure as signature from pg_proc p join pg_namespace n on n.oid=p.pronamespace where (n.nspname='vuk_priv_private' and p.proname like 'comm_%_392') or (n.nspname='public' and p.proname like 'vuk_comm_%_392')
 loop execute format('revoke all on function %s from public,anon,authenticated',f.signature);end loop;
end $$;
grant execute on function vuk_priv_private.comm_my_392(),vuk_priv_private.comm_save_392(boolean,boolean,boolean,text,boolean,text[]),vuk_priv_private.comm_heartbeat_392(),vuk_priv_private.comm_mute_392(text,boolean,boolean),vuk_priv_private.comm_read_ids_392(text[]),vuk_priv_private.comm_typing_set_392(text,boolean),vuk_priv_private.comm_typing_get_392(text) to authenticated;
grant execute on function public.vuk_comm_my_392(),public.vuk_comm_save_392(boolean,boolean,boolean,text,boolean,text[]),public.vuk_comm_heartbeat_392(),public.vuk_comm_mute_392(text,boolean,boolean),public.vuk_comm_read_ids_392(text[]),public.vuk_comm_typing_set_392(text,boolean),public.vuk_comm_typing_get_392(text) to authenticated;
