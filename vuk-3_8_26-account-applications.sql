-- Official-account applications: private requests, admin-only decisions.
create table public.vuk_badge_requests (
  id uuid primary key default gen_random_uuid(),
  handle text not null references public.vuk_users(handle) on update cascade on delete cascade,
  subject_user_id uuid not null references auth.users(id) on delete cascade,
  category text not null check (category in ('person','creator','organization','brand')),
  reason text not null check (char_length(btrim(reason)) between 10 and 800),
  evidence text not null default '' check (char_length(evidence)<=500),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  review_note text not null default '' check (char_length(review_note)<=500),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references auth.users(id) on delete set null,
  check ((status='pending')=(reviewed_at is null))
);
create unique index vuk_badge_requests_one_pending on public.vuk_badge_requests(subject_user_id) where status='pending';
create index vuk_badge_requests_subject_history on public.vuk_badge_requests(subject_user_id,created_at desc);
create index vuk_badge_requests_moderation on public.vuk_badge_requests(status,created_at,id);
create index vuk_badge_requests_handle_idx on public.vuk_badge_requests(handle);
create index vuk_badge_requests_reviewer_idx on public.vuk_badge_requests(reviewed_by);
alter table public.vuk_badge_requests enable row level security;
revoke all on public.vuk_badge_requests from public,anon,authenticated;
grant select(id,handle,category,reason,evidence,status,review_note,created_at,reviewed_at) on public.vuk_badge_requests to authenticated;
grant insert(handle,category,reason,evidence),update(status,review_note) on public.vuk_badge_requests to authenticated;
create policy badge_requests_read_own_or_admin on public.vuk_badge_requests for select to authenticated
 using (subject_user_id=(select auth.uid()) or (select public.vuk_badge_can_moderate()));
create policy badge_requests_insert_own on public.vuk_badge_requests for insert to authenticated
 with check (subject_user_id=(select auth.uid()) and status='pending' and public.vuk_owns_handle_38(handle));
create policy badge_requests_review_admin on public.vuk_badge_requests for update to authenticated
 using (status='pending' and (select public.vuk_badge_can_moderate()))
 with check (status in ('approved','rejected') and (select public.vuk_badge_can_moderate()));

create function vuk_badge_private.prepare_request()
returns trigger language plpgsql security definer set search_path=''
as $$
declare actor uuid:=auth.uid(); bound uuid;
begin
 if actor is null then raise exception 'VUK_REQUEST_AUTH'; end if;
 select auth_user_id into bound from public.vuk_users where handle=new.handle for share;
 if bound is distinct from actor then raise exception 'VUK_REQUEST_OWNER'; end if;
 if exists(select 1 from public.vuk_account_badges where subject_user_id=actor) then
  raise exception 'VUK_REQUEST_ALREADY_VERIFIED';
 end if;
 new.subject_user_id:=actor;
 new.reason:=btrim(new.reason); new.evidence:=btrim(coalesce(new.evidence,''));
 return new;
end;
$$;
revoke all on function vuk_badge_private.prepare_request() from public,anon,authenticated;
create trigger badge_requests_prepare before insert on public.vuk_badge_requests
 for each row execute function vuk_badge_private.prepare_request();

-- Grant the official badge and finalize the request in a single transaction.
create function vuk_badge_private.decide_request()
returns trigger language plpgsql security definer set search_path=''
as $$
declare actor uuid:=auth.uid(); bound uuid;
begin
 if actor is null or not public.vuk_badge_can_moderate() then raise exception 'VUK_REQUEST_ADMIN'; end if;
 if old.status<>'pending' or new.status not in ('approved','rejected') then raise exception 'VUK_REQUEST_FINAL'; end if;
 new.review_note:=btrim(coalesce(new.review_note,''));
 if new.status='rejected' and new.review_note='' then raise exception 'VUK_REQUEST_REASON'; end if;
 if new.status='approved' then
   select auth_user_id into bound from public.vuk_users where handle=old.handle for share;
   if bound is distinct from old.subject_user_id then raise exception 'VUK_REQUEST_OWNER_CHANGED'; end if;
   insert into public.vuk_account_badges(handle,kind) values(old.handle,'official') on conflict(handle) do nothing;
   if not exists(select 1 from public.vuk_account_badges where handle=old.handle and kind='official' and subject_user_id=old.subject_user_id) then
    raise exception 'VUK_REQUEST_BADGE_CONFLICT';
   end if;
 end if;
 new.reviewed_at:=now(); new.reviewed_by:=actor;
 return new;
end;
$$;
revoke all on function vuk_badge_private.decide_request() from public,anon,authenticated;
-- Limit to actual review changes; FK handle updates must not trigger a review.
create trigger badge_requests_decide before update of status,review_note on public.vuk_badge_requests
 for each row execute function vuk_badge_private.decide_request();
