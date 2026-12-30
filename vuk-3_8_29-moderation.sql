-- VUK 3.8.29. Private reports, auditable moderation, scoped account restrictions.
create schema vuk_mod_private;
revoke all on schema vuk_mod_private from public,anon,authenticated;
grant usage on schema vuk_mod_private to authenticated;

create table public.vuk_moderation_reports(
 id uuid primary key default gen_random_uuid(),
 reporter_id uuid not null references auth.users(id) on delete cascade,
 reporter_handle text not null,
 subject_id uuid references auth.users(id) on delete set null,
 subject_handle text not null,
 target_type text not null check(target_type in ('post','story','comment','account')),
 target_id text not null,
 parent_id text not null default '',
 reason text not null check(char_length(btrim(reason)) between 5 and 800),
 status text not null default 'pending' check(status in ('pending','resolved','dismissed')),
 review_note text not null default '',
 created_at timestamptz not null default now(),
 reviewed_at timestamptz,
 reviewed_by uuid references auth.users(id) on delete set null
);
create unique index vuk_mod_reports_pending_unique on public.vuk_moderation_reports(reporter_id,target_type,target_id,parent_id) where status='pending';
create index vuk_mod_reports_queue on public.vuk_moderation_reports(status,created_at,id);
create index vuk_mod_reports_subject on public.vuk_moderation_reports(subject_id);
alter table public.vuk_moderation_reports enable row level security;
revoke all on public.vuk_moderation_reports from public,anon,authenticated;
grant select(id,reporter_handle,subject_handle,target_type,target_id,parent_id,reason,status,review_note,created_at,reviewed_at) on public.vuk_moderation_reports to authenticated;
create policy vuk_mod_reports_admin_read on public.vuk_moderation_reports for select to authenticated using((select public.vuk_badge_can_moderate()));

create table public.vuk_moderation_actions(
 id uuid primary key default gen_random_uuid(),
 subject_id uuid not null references auth.users(id) on delete cascade,
 subject_handle text not null,
 moderator_id uuid references auth.users(id) on delete set null,
 kind text not null check(kind in ('warning','suspend','ban','lift')),
 reason text not null check(char_length(btrim(reason)) between 5 and 800),
 report_id uuid references public.vuk_moderation_reports(id) on delete set null,
 created_at timestamptz not null default now(),
 ends_at timestamptz
);
create index vuk_mod_actions_subject on public.vuk_moderation_actions(subject_id,created_at desc);
create index vuk_mod_actions_report on public.vuk_moderation_actions(report_id);
alter table public.vuk_moderation_actions enable row level security;
revoke all on public.vuk_moderation_actions from public,anon,authenticated;
grant select(id,subject_handle,kind,reason,report_id,created_at,ends_at) on public.vuk_moderation_actions to authenticated;
create policy vuk_mod_actions_read on public.vuk_moderation_actions for select to authenticated
 using(subject_id=(select auth.uid()) or (select public.vuk_badge_can_moderate()));

create table vuk_mod_private.restrictions(
 subject_id uuid primary key references auth.users(id) on delete cascade,
 action_id uuid not null unique references public.vuk_moderation_actions(id) on delete cascade,
 ends_at timestamptz
);
alter table vuk_mod_private.restrictions enable row level security;
revoke all on vuk_mod_private.restrictions from public,anon,authenticated;

create table public.vuk_moderation_appeals(
 id uuid primary key default gen_random_uuid(),
 action_id uuid not null unique references public.vuk_moderation_actions(id) on delete cascade,
 subject_id uuid not null references auth.users(id) on delete cascade,
 subject_handle text not null,
 reason text not null check(char_length(btrim(reason)) between 10 and 800),
 status text not null default 'pending' check(status in ('pending','accepted','rejected')),
 review_note text not null default '',
 created_at timestamptz not null default now(),
 reviewed_at timestamptz,
 reviewed_by uuid references auth.users(id) on delete set null
);
create index vuk_mod_appeals_queue on public.vuk_moderation_appeals(status,created_at,id);
create index vuk_mod_appeals_subject on public.vuk_moderation_appeals(subject_id);
alter table public.vuk_moderation_appeals enable row level security;
revoke all on public.vuk_moderation_appeals from public,anon,authenticated;
grant select(id,action_id,subject_handle,reason,status,review_note,created_at,reviewed_at) on public.vuk_moderation_appeals to authenticated;
create policy vuk_mod_appeals_read on public.vuk_moderation_appeals for select to authenticated
 using(subject_id=(select auth.uid()) or (select public.vuk_badge_can_moderate()));

-- All writes to the new tables go through narrow checked functions, not client DML.
create function vuk_mod_private.restricted()
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from vuk_mod_private.restrictions where subject_id=(select auth.uid()) and (ends_at is null or ends_at>now()))
$$;
revoke all on function vuk_mod_private.restricted() from public,anon,authenticated;
grant execute on function vuk_mod_private.restricted() to authenticated;

create function vuk_mod_private.assert_moderator()
returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.vuk_badge_can_moderate() then raise exception 'VUK_MOD_ADMIN';end if;
end $$;
revoke all on function vuk_mod_private.assert_moderator() from public,anon,authenticated;

-- Existing activity center gets moderation notices; no private reasons copied.
alter table public.vuk_activity drop constraint vuk_activity_kind_check;
alter table public.vuk_activity add constraint vuk_activity_kind_check check(kind in
 ('like','repost','follow','comment','reply','badge_request','badge_approved','badge_rejected',
 'moderation_report','moderation_warning','moderation_suspend','moderation_ban','moderation_lift','moderation_appeal','moderation_appeal_resolved','moderation_report_resolved'));
create function vuk_mod_private.notify_admins(p_kind text,p_key text)
returns void language sql security definer set search_path='' as $$
 insert into public.vuk_activity(recipient_user_id,kind,source_key)
 select user_id,p_kind,p_key from public.vuk_badge_admins where user_id is distinct from auth.uid() on conflict do nothing
$$;
revoke all on function vuk_mod_private.notify_admins(text,text) from public,anon,authenticated;

create function vuk_mod_private.submit_report(p_type text,p_target text,p_parent text,p_reason text)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); reporter text; target_uid uuid; target_handle text; out_id uuid; parent text:=coalesce(p_parent,''); why text:=btrim(coalesce(p_reason,''));
begin
 select handle into reporter from public.vuk_users where auth_user_id=actor;
 if actor is null or reporter is null then raise exception 'VUK_MOD_AUTH';end if;
 if vuk_mod_private.restricted() then raise exception 'VUK_ACCOUNT_RESTRICTED';end if;
 if char_length(why) not between 5 and 800 or p_target is null or char_length(p_target)>100 then raise exception 'VUK_MOD_REPORT_FORMAT';end if;
 if p_type='post' then
  parent:='';select p.handle,o.owner_id into target_handle,target_uid from public.vuk_posts p join vuk_post_private.owners o on o.post_id=p.id where p.id=p_target;
 elsif p_type='story' then
  parent:='';
  select s.handle,u.auth_user_id into target_handle,target_uid from public.vuk_stories s left join public.vuk_users u on u.handle=s.handle where s.id=p_target and (s.expires_at>now() or exists(select 1 from public.vuk_story_highlights h where h.story_id=s.id));
  if target_handle is null then select h.owner_handle,u.auth_user_id into target_handle,target_uid from public.vuk_story_highlights h left join public.vuk_users u on u.handle=h.owner_handle where h.story_id=p_target limit 1;end if;
 elsif p_type='comment' then
  select c.value->>'handle',o.owner_id into target_handle,target_uid from public.vuk_posts p cross join lateral jsonb_array_elements(case when jsonb_typeof(p.comments)='array' then p.comments else '[]'::jsonb end) c left join vuk_post_private.comment_owners o on o.post_id=p.id and o.comment_id=c.value->>'id' where p.id=parent and c.value->>'id'=p_target limit 1;
 elsif p_type='account' then
  parent:='';select handle,auth_user_id into target_handle,target_uid from public.vuk_users where handle=p_target;
 else raise exception 'VUK_MOD_REPORT_FORMAT';end if;
 if target_handle is null then raise exception 'VUK_MOD_TARGET';end if;
 if target_uid=actor or target_handle=reporter then raise exception 'VUK_MOD_SELF';end if;
 if (select count(*) from public.vuk_moderation_reports where reporter_id=actor and created_at>now()-interval '1 day')>=15 then raise exception 'VUK_MOD_RATE';end if;
 insert into public.vuk_moderation_reports(reporter_id,reporter_handle,subject_id,subject_handle,target_type,target_id,parent_id,reason)
 values(actor,reporter,target_uid,target_handle,p_type,p_target,parent,why) returning id into out_id;
 perform vuk_mod_private.notify_admins('moderation_report',out_id::text);
 return out_id;
end $$;
revoke all on function vuk_mod_private.submit_report(text,text,text,text) from public,anon,authenticated;
grant execute on function vuk_mod_private.submit_report(text,text,text,text) to authenticated;
create function public.vuk_report_3829(p_type text,p_target text,p_parent text,p_reason text)
returns uuid language sql security invoker set search_path='' as $$select vuk_mod_private.submit_report(p_type,p_target,p_parent,p_reason)$$;

-- Common action helper: administrator-only, never target an administrator.
create function vuk_mod_private.apply_action(p_subject uuid,p_handle text,p_action text,p_reason text,p_report uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); result uuid; action_kind text; deadline timestamptz; why text:=btrim(coalesce(p_reason,''));
begin
 perform vuk_mod_private.assert_moderator();
 if p_subject is null or not exists(select 1 from public.vuk_users where auth_user_id=p_subject and handle=p_handle) then raise exception 'VUK_MOD_TARGET';end if;
 if p_subject=actor or exists(select 1 from public.vuk_badge_admins where user_id=p_subject) then raise exception 'VUK_MOD_ADMIN_PROTECTED';end if;
 if char_length(why) not between 5 and 800 then raise exception 'VUK_MOD_REASON';end if;
 case p_action
 when 'warning' then action_kind:='warning';
 when 'suspend_1' then action_kind:='suspend';deadline:=now()+interval '1 day';
 when 'suspend_7' then action_kind:='suspend';deadline:=now()+interval '7 days';
 when 'suspend_30' then action_kind:='suspend';deadline:=now()+interval '30 days';
 when 'ban' then action_kind:='ban';
 when 'lift' then action_kind:='lift';
 else raise exception 'VUK_MOD_ACTION';end case;
 -- Serialize all decisions for this identity.
 perform 1 from public.vuk_users where auth_user_id=p_subject and handle=p_handle for update;
 if action_kind='lift' and not exists(select 1 from vuk_mod_private.restrictions where subject_id=p_subject and (ends_at is null or ends_at>now())) then raise exception 'VUK_MOD_NO_RESTRICTION';end if;
 insert into public.vuk_moderation_actions(subject_id,subject_handle,moderator_id,kind,reason,report_id,ends_at) values(p_subject,p_handle,actor,action_kind,why,p_report,deadline) returning id into result;
 if action_kind in ('suspend','ban') then
  insert into vuk_mod_private.restrictions(subject_id,action_id,ends_at) values(p_subject,result,deadline)
   on conflict(subject_id) do update set action_id=excluded.action_id,ends_at=excluded.ends_at;
 elsif action_kind='lift' then delete from vuk_mod_private.restrictions where subject_id=p_subject;end if;
 insert into public.vuk_activity(recipient_user_id,kind,source_key) values(p_subject,'moderation_'||action_kind,result::text) on conflict do nothing;
 return result;
end $$;
revoke all on function vuk_mod_private.apply_action(uuid,text,text,text,uuid) from public,anon,authenticated;

create function vuk_mod_private.act_on_account(p_handle text,p_action text,p_reason text)
returns uuid language plpgsql security definer set search_path='' as $$
declare subject uuid;
begin
 perform vuk_mod_private.assert_moderator();
 select auth_user_id into subject from public.vuk_users where handle=p_handle;
 return vuk_mod_private.apply_action(subject,p_handle,p_action,p_reason,null);
end $$;
revoke all on function vuk_mod_private.act_on_account(text,text,text) from public,anon,authenticated;
grant execute on function vuk_mod_private.act_on_account(text,text,text) to authenticated;
create function public.vuk_mod_account_3829(p_handle text,p_action text,p_reason text)
returns uuid language sql security invoker set search_path='' as $$select vuk_mod_private.act_on_account(p_handle,p_action,p_reason)$$;

create function vuk_mod_private.resolve_report(p_id uuid,p_action text,p_reason text)
returns uuid language plpgsql security definer set search_path='' as $$
declare r public.vuk_moderation_reports%rowtype; why text:=btrim(coalesce(p_reason,'')); action_id uuid;
begin
 perform vuk_mod_private.assert_moderator();
 if char_length(why) not between 5 and 800 then raise exception 'VUK_MOD_REASON';end if;
 select * into r from public.vuk_moderation_reports where id=p_id and status='pending' for update;
 if not found then raise exception 'VUK_MOD_FINAL';end if;
 if p_action not in ('dismiss','close','warning','suspend_1','suspend_7','suspend_30','ban') or p_action is null then raise exception 'VUK_MOD_ACTION';end if;
 if p_action not in ('dismiss','close') then action_id:=vuk_mod_private.apply_action(r.subject_id,r.subject_handle,p_action,why,r.id);end if;
 update public.vuk_moderation_reports set status=case when p_action='dismiss' then 'dismissed' else 'resolved' end,review_note=why,reviewed_at=now(),reviewed_by=auth.uid() where id=r.id;
 insert into public.vuk_activity(recipient_user_id,kind,source_key) values(r.reporter_id,'moderation_report_resolved',r.id::text) on conflict do nothing;
 return r.id;
end $$;
revoke all on function vuk_mod_private.resolve_report(uuid,text,text) from public,anon,authenticated;
grant execute on function vuk_mod_private.resolve_report(uuid,text,text) to authenticated;
create function public.vuk_mod_report_3829(p_id uuid,p_action text,p_reason text)
returns uuid language sql security invoker set search_path='' as $$select vuk_mod_private.resolve_report(p_id,p_action,p_reason)$$;

create function vuk_mod_private.submit_appeal(p_action uuid,p_reason text)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); a public.vuk_moderation_actions%rowtype; out_id uuid; why text:=btrim(coalesce(p_reason,''));
begin
 if actor is null or char_length(why) not between 10 and 800 then raise exception 'VUK_MOD_APPEAL_FORMAT';end if;
 select * into a from public.vuk_moderation_actions where id=p_action and subject_id=actor and kind in ('warning','suspend','ban');
 if not found then raise exception 'VUK_MOD_APPEAL_OWNER';end if;
 insert into public.vuk_moderation_appeals(action_id,subject_id,subject_handle,reason) values(a.id,actor,a.subject_handle,why) returning id into out_id;
 perform vuk_mod_private.notify_admins('moderation_appeal',out_id::text);
 return out_id;
end $$;
revoke all on function vuk_mod_private.submit_appeal(uuid,text) from public,anon,authenticated;
grant execute on function vuk_mod_private.submit_appeal(uuid,text) to authenticated;
create function public.vuk_appeal_3829(p_action uuid,p_reason text)
returns uuid language sql security invoker set search_path='' as $$select vuk_mod_private.submit_appeal(p_action,p_reason)$$;

create function vuk_mod_private.decide_appeal(p_id uuid,p_decision text,p_reason text)
returns uuid language plpgsql security definer set search_path='' as $$
declare a public.vuk_moderation_appeals%rowtype; why text:=btrim(coalesce(p_reason,''));
begin
 perform vuk_mod_private.assert_moderator();
 if p_decision is null or p_decision not in ('accepted','rejected') or char_length(why) not between 5 and 800 then raise exception 'VUK_MOD_REASON';end if;
 select * into a from public.vuk_moderation_appeals where id=p_id and status='pending' for update;
 if not found then raise exception 'VUK_MOD_FINAL';end if;
 -- Only reverse the appealed restriction, never a newer decision.
 if p_decision='accepted' then
  perform 1 from public.vuk_users where auth_user_id=a.subject_id for update;
  if exists(select 1 from vuk_mod_private.restrictions where subject_id=a.subject_id and action_id=a.action_id and (ends_at is null or ends_at>now())) then
   perform vuk_mod_private.apply_action(a.subject_id,a.subject_handle,'lift',why,null);
  end if;
 end if;
 update public.vuk_moderation_appeals set status=p_decision,review_note=why,reviewed_at=now(),reviewed_by=auth.uid() where id=a.id;
 insert into public.vuk_activity(recipient_user_id,kind,source_key) values(a.subject_id,'moderation_appeal_resolved',a.id::text) on conflict do nothing;
 return a.id;
end $$;
revoke all on function vuk_mod_private.decide_appeal(uuid,text,text) from public,anon,authenticated;
grant execute on function vuk_mod_private.decide_appeal(uuid,text,text) to authenticated;
create function public.vuk_mod_appeal_3829(p_id uuid,p_decision text,p_reason text)
returns uuid language sql security invoker set search_path='' as $$select vuk_mod_private.decide_appeal(p_id,p_decision,p_reason)$$;

-- Safe status/queue reads. Reporters see the state, not private moderator notes.
create function vuk_mod_private.my_status()
returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('restricted',vuk_mod_private.restricted(),'active',
  (select jsonb_build_object('id',a.id,'kind',a.kind,'reason',a.reason,'created_at',a.created_at,'ends_at',r.ends_at)
   from vuk_mod_private.restrictions r join public.vuk_moderation_actions a on a.id=r.action_id where r.subject_id=(select auth.uid()) and (r.ends_at is null or r.ends_at>now())))
$$;
revoke all on function vuk_mod_private.my_status() from public,anon,authenticated;
grant execute on function vuk_mod_private.my_status() to authenticated;
create function public.vuk_my_moderation_3829()
returns jsonb language sql stable security invoker set search_path='' as $$select vuk_mod_private.my_status()$$;

create function vuk_mod_private.my_reports()
returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(to_jsonb(s) order by s.created_at desc),'[]'::jsonb) from
 (select id,target_type,target_id,subject_handle,reason,status,created_at,reviewed_at from public.vuk_moderation_reports where reporter_id=(select auth.uid()) order by created_at desc limit 50) s
$$;
revoke all on function vuk_mod_private.my_reports() from public,anon,authenticated;
grant execute on function vuk_mod_private.my_reports() to authenticated;
create function public.vuk_my_reports_3829()
returns jsonb language sql stable security invoker set search_path='' as $$select vuk_mod_private.my_reports()$$;

create function vuk_mod_private.admin_accounts(p_query text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare out_rows jsonb; q text:=left(btrim(coalesce(p_query,'')),80);
begin
 perform vuk_mod_private.assert_moderator();
 select coalesce(jsonb_agg(to_jsonb(x) order by x.handle),'[]'::jsonb) into out_rows from
 (select u.handle,u.name,(r.action_id is not null) restricted,r.ends_at,exists(select 1 from public.vuk_badge_admins a where a.user_id=u.auth_user_id) administrator
  from public.vuk_users u left join vuk_mod_private.restrictions r on r.subject_id=u.auth_user_id and (r.ends_at is null or r.ends_at>now())
  where u.auth_user_id is not null and (q='' or u.handle ilike '%'||q||'%' or u.name ilike '%'||q||'%') order by u.handle limit 50) x;
 return out_rows;
end $$;
revoke all on function vuk_mod_private.admin_accounts(text) from public,anon,authenticated;
grant execute on function vuk_mod_private.admin_accounts(text) to authenticated;
create function public.vuk_mod_accounts_3829(p_query text)
returns jsonb language sql security invoker set search_path='' as $$select vuk_mod_private.admin_accounts(p_query)$$;

-- Explicit RPC grants; no direct access for anonymous clients.
do $$declare f text;begin
 foreach f in array array['vuk_report_3829(text,text,text,text)','vuk_mod_account_3829(text,text,text)','vuk_mod_report_3829(uuid,text,text)','vuk_appeal_3829(uuid,text)','vuk_mod_appeal_3829(uuid,text,text)','vuk_my_moderation_3829()','vuk_my_reports_3829()','vuk_mod_accounts_3829(text)'] loop
  execute 'revoke all on function public.'||f||' from public,anon,authenticated';
  execute 'grant execute on function public.'||f||' to authenticated';
 end loop;
end $$;

-- Database-level write guard: works even for old PWA versions and for the
-- privileged narrowly-scoped interaction RPCs from 3.8.28.
create function vuk_mod_private.guard_writes()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null and current_setting('role',true) in ('anon','authenticated') then raise exception 'VUK_MOD_AUTH';end if;
 if vuk_mod_private.restricted() then raise exception 'VUK_ACCOUNT_RESTRICTED';end if;
 return null;
end $$;
revoke all on function vuk_mod_private.guard_writes() from public,anon,authenticated;
do $$declare tbl text;begin
 foreach tbl in array array['vuk_posts','vuk_post_engagement','vuk_follows','vuk_messages','vuk_stories','vuk_story_highlights','vuk_story_reactions','vuk_users','vuk_badge_requests','vuk_account_badges','vuk_music_submissions','vuk_music_tracks','vuk_rooms'] loop
  execute format('create trigger vuk_mod_guard_3829 before insert or update or delete on public.%I for each statement execute function vuk_mod_private.guard_writes()',tbl);
 end loop;
end $$;
-- Block bypass by signing out before writing to the legacy rooms table.
revoke insert,update,delete,truncate,trigger,references on public.vuk_rooms from anon;
revoke truncate,trigger,references on public.vuk_rooms from authenticated;
-- Restrictive storage policies intersect the already permitted bucket policies.
create policy vuk_mod_media_insert_guard on storage.objects as restrictive for insert to authenticated
 with check(bucket_id not in ('vuk_media','vuk_music_catalog','vuk_story_music') or not (select vuk_mod_private.restricted()));
create policy vuk_mod_media_update_guard on storage.objects as restrictive for update to authenticated
 using(bucket_id not in ('vuk_media','vuk_music_catalog','vuk_story_music') or not (select vuk_mod_private.restricted()))
 with check(bucket_id not in ('vuk_media','vuk_music_catalog','vuk_story_music') or not (select vuk_mod_private.restricted()));
create policy vuk_mod_media_delete_guard on storage.objects as restrictive for delete to authenticated
 using(bucket_id not in ('vuk_media','vuk_music_catalog','vuk_story_music') or not (select vuk_mod_private.restricted()));
