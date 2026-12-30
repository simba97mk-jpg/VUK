create table public.vuk_post_engagement (
  post_id text not null references public.vuk_posts(id) on delete cascade,
  handle text not null references public.vuk_users(handle) on update cascade on delete cascade,
  kind text not null check (kind in ('like','repost')),
  created_at timestamptz not null default now(),
  primary key (post_id,kind,handle)
);
create index vuk_post_engagement_list_idx on public.vuk_post_engagement(post_id,kind,created_at desc,handle);
create index vuk_post_engagement_profile_idx on public.vuk_post_engagement(handle,kind,created_at desc,post_id);
alter table public.vuk_post_engagement enable row level security;
revoke all on table public.vuk_post_engagement from public,anon,authenticated;
grant select,delete on table public.vuk_post_engagement to authenticated;
grant insert(post_id,handle,kind) on table public.vuk_post_engagement to authenticated;
create policy vuk_engagement_read_3824 on public.vuk_post_engagement for select to authenticated
  using ((select auth.uid()) is not null);
create policy vuk_engagement_insert_3824 on public.vuk_post_engagement for insert to authenticated
  with check (public.vuk_owns_handle_38(handle));
create policy vuk_engagement_delete_3824 on public.vuk_post_engagement for delete to authenticated
  using (public.vuk_owns_handle_38(handle));
create function public.vuk_post_engagement_stats(p_ids text[], p_viewer text)
returns table(post_id text, likes_count bigint, reposts_count bigint, my_like boolean, my_repost boolean)
language sql stable security invoker set search_path = ''
as $$
  select ids.id,
    count(e.handle) filter (where e.kind='like'),
    count(e.handle) filter (where e.kind='repost'),
    coalesce(bool_or(e.kind='like' and e.handle=p_viewer),false),
    coalesce(bool_or(e.kind='repost' and e.handle=p_viewer),false)
  from (select distinct unnest(p_ids) id) ids
  join public.vuk_posts p on p.id=ids.id
  left join public.vuk_post_engagement e on e.post_id=ids.id
  where cardinality(p_ids) between 1 and 100
    and public.vuk_owns_handle_38(p_viewer)
  group by ids.id;
$$;
revoke all on function public.vuk_post_engagement_stats(text[],text) from public,anon,authenticated;
grant execute on function public.vuk_post_engagement_stats(text[],text) to authenticated;
