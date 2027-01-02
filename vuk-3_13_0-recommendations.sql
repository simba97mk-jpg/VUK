-- VUK 3.13: account-scoped feed controls, ranked discovery, owner-only insights.
create table if not exists vuk_priv_private.rec_settings_313(
 user_id uuid primary key references auth.users(id) on delete cascade,
 personalized boolean not null default true
);
create table if not exists vuk_priv_private.rec_hidden_313(
 user_id uuid not null references auth.users(id) on delete cascade,
 post_id text not null references public.vuk_posts(id) on delete cascade,
 created_at timestamptz not null default now(),primary key(user_id,post_id)
);
alter table vuk_priv_private.rec_settings_313 enable row level security;
alter table vuk_priv_private.rec_hidden_313 enable row level security;
revoke all on vuk_priv_private.rec_settings_313,vuk_priv_private.rec_hidden_313 from public,anon,authenticated;
create index if not exists vuk_rec_hidden_post_313 on vuk_priv_private.rec_hidden_313(post_id);
create index if not exists vuk_rec_post_date_313 on public.vuk_posts(type,created_at desc,id);
create index if not exists vuk_rec_post_region_313 on public.vuk_posts((coalesce(region,city)),type,created_at desc,id);
create index if not exists vuk_rec_engagement_actor_313 on public.vuk_post_engagement(lower(handle),created_at desc);
create or replace function vuk_priv_private.rec_tags_313(body text) returns text[]
language sql immutable set search_path='' as $$
 select coalesce(array_agg(t order by t),'{}'::text[]) from
 (select distinct lower(m[1]) t from regexp_matches(left(coalesce(body,''),12000),'(#[[:alnum:]_]{1,64})','g') m limit 20) x
$$;
create or replace function vuk_priv_private.rec_available_313(a uuid,p_id text,p_handle text,public_only boolean) returns boolean
language sql stable security definer set search_path='' as $$
 select vuk_priv_private.content_visible(p_handle,false)
 and not exists(select 1 from vuk_priv_private.rec_hidden_313 h where h.user_id=a and h.post_id=p_id)
 and not exists(select 1 from vuk_priv_private.comm_mutes_392 m where m.owner_id=a and m.target_id=vuk_priv_private.id_for(p_handle) and m.posts)
 and (not public_only or (vuk_priv_private.id_for(p_handle) is not null and not coalesce((select is_private from vuk_priv_private.settings where user_id=vuk_priv_private.id_for(p_handle)),false)))
$$;
create or replace function vuk_priv_private.rec_settings_action_313(p_action text,p_post text,p_on boolean) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); me text:=vuk_priv_private.actor_handle();
begin
 if p_action='hide' then
   if not exists(select 1 from public.vuk_posts p where p.id=p_post and lower(p.handle)<>lower(me) and vuk_priv_private.content_visible(p.handle,false)) then raise exception 'VUK_REC_ACCESS';end if;
   -- Serialize each user's hide list; cap to the newest 500 choices.
   perform pg_advisory_xact_lock(hashtextextended(a::text,313));
   insert into vuk_priv_private.rec_hidden_313(user_id,post_id) values(a,p_post) on conflict(user_id,post_id) do update set created_at=now();
   delete from vuk_priv_private.rec_hidden_313 h where h.user_id=a and h.post_id in
     (select q.post_id from vuk_priv_private.rec_hidden_313 q where q.user_id=a order by q.created_at desc,q.post_id offset 500);
 elsif p_action='unhide' then
   delete from vuk_priv_private.rec_hidden_313 where user_id=a and post_id=p_post;
 elsif p_action='restore' then
   delete from vuk_priv_private.rec_hidden_313 where user_id=a;
 elsif p_action='personal' and p_on is not null then
   insert into vuk_priv_private.rec_settings_313(user_id,personalized) values(a,p_on) on conflict(user_id) do update set personalized=excluded.personalized;
 elsif p_action is distinct from 'get' then raise exception 'VUK_REC_ACTION';
 end if;
 return jsonb_build_object('personalized',coalesce((select personalized from vuk_priv_private.rec_settings_313 where user_id=a),true),
 'hidden',coalesce((select jsonb_agg(post_id order by created_at desc) from vuk_priv_private.rec_hidden_313 where user_id=a),'[]'::jsonb));
end $$;
create or replace function public.vuk_rec_settings_313(p_action text default 'get',p_post text default null,p_on boolean default null) returns jsonb
language sql security invoker set search_path='' as $$ select vuk_priv_private.rec_settings_action_313(p_action,p_post,p_on) $$;
-- Only visible posts may contribute to recommendations.
create or replace function vuk_priv_private.rec_history_313(a uuid,me text) returns table(author text,tags text[])
language sql stable security definer set search_path='' as $$
 select lower(p.handle),vuk_priv_private.rec_tags_313(p.text)
 from public.vuk_post_engagement e join public.vuk_posts p on p.id=e.post_id
 where lower(e.handle)=lower(me) and lower(p.handle)<>lower(me) and e.kind in ('like','repost')
 and vuk_priv_private.rec_available_313(a,p.id,p.handle,false)
 order by e.created_at desc limit 100
$$;
create or replace function vuk_priv_private.rec_feed_313(p_region text,p_mode text,p_type text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); me text:=vuk_priv_private.actor_handle(); home text;
 personalize boolean:=coalesce((select personalized from vuk_priv_private.rec_settings_313 where user_id=a),true);
begin
 if p_mode not in ('forYou','following','popular') or p_type not in ('post','video') or length(coalesce(p_region,''))>100 then raise exception 'VUK_REC_INPUT';end if;
 select coalesce(region,city) into home from public.vuk_users where auth_user_id=a;
 return (with candidates as materialized (
   select p as post,p.id,p.handle,p.created_at,coalesce(p.region,p.city) as region,vuk_priv_private.rec_tags_313(p.text) tags,
   case when jsonb_typeof(p.comments)='array' then jsonb_array_length(p.comments) else 0 end comments
   from public.vuk_posts p
   where p.type=p_type and (p_region='Вся Україна' or coalesce(p.region,p.city)=p_region)
   and vuk_priv_private.rec_available_313(a,p.id,p.handle,false)
   and (p_mode<>'following' or vuk_priv_private.follows(me,p.handle))
   order by p.created_at desc nulls last,p.id limit 500
 ), history as materialized (select * from vuk_priv_private.rec_history_313(a,me) where personalize and p_mode='forYou'),
 scored as (
   select c.*,greatest(0,coalesce(extract(epoch from (now()-c.created_at))/3600,10000)) age_hours,
   ln(1+3*(select count(*) from public.vuk_post_engagement e where e.post_id=c.id and e.kind='like')+
      4*(select count(*) from public.vuk_post_engagement e where e.post_id=c.id and e.kind='repost')+5*c.comments+
      .12*least(10000,(select count(*) from vuk_post_private.daily_views d where d.post_id=c.id))) engagement,
   least(9,(select count(*)*.8 from history h where h.author=lower(c.handle))+(select count(*)*1.8 from history h where h.tags&&c.tags)) interest
   from candidates c
 ), ordered as (
   select post,id,created_at,case
    when p_mode='following' then -age_hours
    when p_mode='popular' then engagement*2.5+6/(1+age_hours/36)
    else engagement+10/(1+age_hours/36)+case when personalize then interest+
      case when region=home then 2 else 0 end+case when vuk_priv_private.follows(me,handle) then 2 else 0 end else 0 end
   end score from scored
   order by score desc,created_at desc nulls last,id limit 80
 )
 select coalesce(jsonb_agg(to_jsonb(post) order by score desc,created_at desc nulls last,id),'[]'::jsonb) from ordered);
end $$;
create or replace function public.vuk_rec_feed_313(p_region text,p_mode text,p_type text) returns jsonb
language sql stable security invoker set search_path='' as $$ select vuk_priv_private.rec_feed_313(p_region,p_mode,p_type) $$;
create or replace function vuk_priv_private.rec_discover_313(p_region text,p_tag text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); me text:=vuk_priv_private.actor_handle(); home text;
 personalize boolean:=coalesce((select personalized from vuk_priv_private.rec_settings_313 where user_id=a),true);
begin
 if length(coalesce(p_region,''))>100 or (p_tag is not null and p_tag !~ '^#[[:alnum:]_]{1,64}$') then raise exception 'VUK_REC_INPUT';end if;
 select coalesce(region,city) into home from public.vuk_users where auth_user_id=a;
 return (with recent as materialized (
   select p.id,p.type,p.handle,p.author,left(coalesce(p.text,''),220) excerpt,p.created_at,vuk_priv_private.rec_tags_313(p.text) tags,
    (select count(*) from public.vuk_post_engagement e where e.post_id=p.id and e.kind='like') likes,
    (select count(*) from public.vuk_post_engagement e where e.post_id=p.id and e.kind='repost') reposts,
    case when jsonb_typeof(p.comments)='array' then jsonb_array_length(p.comments) else 0 end comments
   from public.vuk_posts p where p.type in ('post','video') and p.created_at>=now()-interval '7 days'
   and (p_region='Вся Україна' or coalesce(p.region,p.city)=p_region)
   and vuk_priv_private.rec_available_313(a,p.id,p.handle,true)
   order by p.created_at desc,p.id limit 500
 ), trends as (
   select id,type,handle,author,excerpt,created_at,likes,reposts,comments,likes*3+reposts*4+comments*5 score from recent
   where p_tag is null or lower(p_tag)=any(tags)
   order by score desc,created_at desc,id limit 40
 ), tags as (
   select tag,count(*) posts from recent r cross join lateral unnest(r.tags) tag
   group by tag order by posts desc,tag limit 20
 ), history as materialized (select * from vuk_priv_private.rec_history_313(a,me) where personalize),
 people as (
   select u.handle,u.name,u.city,u.region,u.avatar,
   (personalize and coalesce(u.region,u.city)=home) nearby,
   (personalize and exists(select 1 from recent r join history h on r.tags&&h.tags where lower(r.handle)=lower(u.handle))) interest
   from public.vuk_users u where u.auth_user_id is not null and u.auth_user_id<>a
   and (p_region='Вся Україна' or coalesce(u.region,u.city)=p_region)
   and vuk_priv_private.profile_visible(u.handle)
   and not vuk_priv_private.follows(me,u.handle)
   and not exists(select 1 from vuk_priv_private.settings s where s.user_id=u.auth_user_id and s.is_private)
   and not exists(select 1 from vuk_priv_private.comm_mutes_392 m where m.owner_id=a and m.target_id=u.auth_user_id and m.posts)
   order by interest desc,nearby desc,u.created_at desc nulls last,u.handle limit 12
 )
 select jsonb_build_object('posts',coalesce((select jsonb_agg(to_jsonb(t) order by score desc,created_at desc,id) from trends t),'[]'::jsonb),
 'tags',coalesce((select jsonb_agg(to_jsonb(t) order by posts desc,tag) from tags t),'[]'::jsonb),
 'people',coalesce((select jsonb_agg(jsonb_build_object('handle',u.handle,'name',u.name,'city',u.city,'region',u.region,'avatar',u.avatar,'reason',case when u.interest then 'Спільні теми' when u.nearby then 'Твій регіон' else 'У ВУК' end) order by u.interest desc,u.nearby desc,u.handle) from people u),'[]'::jsonb)));
end $$;
create or replace function public.vuk_rec_discover_313(p_region text,p_tag text default null) returns jsonb
language sql stable security invoker set search_path='' as $$ select vuk_priv_private.rec_discover_313(p_region,p_tag) $$;
create or replace function vuk_priv_private.rec_insights_313(p_post text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); out_data jsonb;
begin
 if not vuk_post_private.owns_post(p_post) then raise exception 'VUK_REC_ACCESS';end if;
 select jsonb_build_object('views',coalesce(p.views,0),
 'reach',(select count(distinct viewer_id) from vuk_post_private.daily_views d where d.post_id=p.id and d.viewer_id<>a),
 'likes',(select count(*) from public.vuk_post_engagement e where e.post_id=p.id and e.kind='like'),
 'reposts',(select count(*) from public.vuk_post_engagement e where e.post_id=p.id and e.kind='repost'),
 'comments',case when jsonb_typeof(p.comments)='array' then jsonb_array_length(p.comments) else 0 end,
 'days',(select jsonb_agg(jsonb_build_object('date',g.day::date,'views',(select count(*) from vuk_post_private.daily_views d where d.post_id=p.id and d.viewed_on=g.day::date and d.viewer_id<>a)) order by g.day) from generate_series((now() at time zone 'UTC')::date-6,(now() at time zone 'UTC')::date,interval '1 day') g(day))) into out_data
 from public.vuk_posts p where p.id=p_post;
 return out_data;
end $$;
create or replace function public.vuk_rec_insights_313(p_post text) returns jsonb
language sql stable security invoker set search_path='' as $$ select vuk_priv_private.rec_insights_313(p_post) $$;
revoke all on function vuk_priv_private.rec_tags_313(text),vuk_priv_private.rec_available_313(uuid,text,text,boolean),vuk_priv_private.rec_history_313(uuid,text),
 vuk_priv_private.rec_settings_action_313(text,text,boolean),vuk_priv_private.rec_feed_313(text,text,text),vuk_priv_private.rec_discover_313(text,text),vuk_priv_private.rec_insights_313(text),
 public.vuk_rec_settings_313(text,text,boolean),public.vuk_rec_feed_313(text,text,text),public.vuk_rec_discover_313(text,text),public.vuk_rec_insights_313(text) from public,anon,authenticated;
grant execute on function vuk_priv_private.rec_settings_action_313(text,text,boolean),vuk_priv_private.rec_feed_313(text,text,text),vuk_priv_private.rec_discover_313(text,text),vuk_priv_private.rec_insights_313(text),
 public.vuk_rec_settings_313(text,text,boolean),public.vuk_rec_feed_313(text,text,text),public.vuk_rec_discover_313(text,text),public.vuk_rec_insights_313(text) to authenticated;
