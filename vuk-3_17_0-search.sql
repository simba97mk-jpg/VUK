-- VUK 3.17.0 — global discovery. Authenticated, public content only.
create or replace function vuk_priv_private.search_terms_317(body text,q text) returns boolean
language sql immutable set search_path='' as $$
 select not exists(select 1 from unnest(regexp_split_to_array(btrim(coalesce(q,'')),'[[:space:]]+')) t where strpos(lower(coalesce(body,'')),lower(t))=0)
$$;
create or replace function vuk_priv_private.search_region_317(city text,region text,r text) returns boolean
language sql immutable set search_path='' as $$
 select coalesce(r,'') in ('','вся україна') or lower(city)=r or lower(region)=r
$$;
create or replace function vuk_priv_private.search_317(p_mode text,p_query text,p_region text,p_offset integer default 0,p_limit integer default 24) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); q text:=lower(btrim(coalesce(p_query,''))); r text:=lower(btrim(coalesce(p_region,'')));
 off integer:=coalesce(p_offset,0); lim integer:=coalesce(p_limit,24); rows jsonb:='[]'::jsonb; more boolean; exact_tag boolean; section text; result jsonb:='{}'::jsonb;
begin
 if p_mode is null or p_mode not in ('all','people','posts','videos','tags','tag','groups','trends') or length(q)>120 or length(r)>100 or off not between 0 and 10000 or lim not between 1 and 30 then raise exception 'VUK_SEARCH_INPUT';end if;
 exact_tag:=q~'^#[[:alnum:]_]{1,64}$';
 if p_mode='tag' and not exact_tag then raise exception 'VUK_SEARCH_TAG';end if;
 if p_mode='all' then
   foreach section in array array['people','posts','videos','tags','groups'] loop
     result:=result||jsonb_build_object(section,vuk_priv_private.search_317(section,q,r,0,5));
   end loop;
   return result;
 elsif p_mode='people' then
   select coalesce(jsonb_agg(to_jsonb(t) - 'rank' order by t.rank,t.name,t.handle),'[]'::jsonb) into rows from (
      select u.handle,u.name,u.city,u.region,u.avatar,u.bio,
       case when lower(u.handle)=ltrim(q,'@') then 0 when lower(u.name)=q then 1 when strpos(lower(u.handle),ltrim(q,'@'))=1 then 2 else 3 end rank
      from public.vuk_users u where u.auth_user_id is not null and u.auth_user_id<>a
      and vuk_priv_private.profile_visible(u.handle)
      and vuk_priv_private.search_region_317(u.city,u.region,r)
      and vuk_priv_private.search_terms_317(concat_ws(' ',u.handle,u.name,u.city,u.region),ltrim(q,'@'))
      order by rank,u.name,u.handle offset off limit lim+1
   ) t;
 elsif p_mode in ('posts','videos','tag') then
   select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc nulls last,t.id),'[]'::jsonb) into rows from (
     select p.id,p.type,p.handle,p.author,p.city,p.region,left(coalesce(p.text,''),240) excerpt,p.created_at
     from public.vuk_posts p
     where p.type in ('post','video')
       and (p_mode='tag' or p.type=case when p_mode='videos' then 'video' else 'post' end)
       and vuk_priv_private.search_region_317(p.city,p.region,r)
       and (case when exact_tag then q=any(vuk_priv_private.rec_tags_313(p.text)) else vuk_priv_private.search_terms_317(concat_ws(' ',p.text,p.author,p.handle),q) end)
       and vuk_priv_private.rec_available_313(a,p.id,p.handle,true)
     order by p.created_at desc nulls last,p.id offset off limit lim+1
   ) t;
 elsif p_mode='tags' then
   select coalesce(jsonb_agg(to_jsonb(t) order by t.posts desc,t.tag),'[]'::jsonb) into rows from (
     select z.tag,count(*) posts from public.vuk_posts p cross join lateral unnest(vuk_priv_private.rec_tags_313(p.text)) z(tag)
     where p.type in ('post','video') and vuk_priv_private.search_region_317(p.city,p.region,r)
       and strpos(z.tag,'#'||ltrim(q,'#'))>0 -- prefix for hashtag discovery
       and vuk_priv_private.rec_available_313(a,p.id,p.handle,true)
     group by z.tag order by posts desc,z.tag offset off limit lim+1
   ) t;
 elsif p_mode='groups' then
   select coalesce(jsonb_agg(vuk_priv_private.group_card_311(t.id,a) order by t.name,t.id),'[]'::jsonb) into rows from (
     select g.id,g.name from vuk_priv_private.groups_311 g where g.visibility='open'
       and not vuk_priv_private.blocked_pair(a,g.owner_id)
       and not exists(select 1 from vuk_priv_private.group_bans_311 b where b.group_id=g.id and b.user_id=a)
       and vuk_priv_private.search_terms_317(concat_ws(' ',g.name,g.description),q)
     order by g.name,g.id offset off limit lim+1
   ) t;
 elsif p_mode='trends' then
   return (with recent as materialized (
     select p.id,p.type,p.handle,p.author,p.city,p.region,left(coalesce(p.text,''),240) excerpt,p.created_at,vuk_priv_private.rec_tags_313(p.text) tags,
       (select count(*) from public.vuk_post_engagement e where e.post_id=p.id and e.kind='like') likes,
       (select count(*) from public.vuk_post_engagement e where e.post_id=p.id and e.kind='repost') reposts,
       case when jsonb_typeof(p.comments)='array' then jsonb_array_length(p.comments) else 0 end comments
     from public.vuk_posts p where p.type in ('post','video') and p.created_at>=now()-interval '7 days'
       and vuk_priv_private.search_region_317(p.city,p.region,r)
       and vuk_priv_private.rec_available_313(a,p.id,p.handle,true)
       and (q='' or case when exact_tag then q=any(vuk_priv_private.rec_tags_313(p.text)) else vuk_priv_private.search_terms_317(concat_ws(' ',p.text,p.author,p.handle),q) end)
     order by p.created_at desc,p.id limit 500
   ), ranked as (
     select *,likes*3+reposts*4+comments*5 score from recent order by score desc,created_at desc,id limit 20
   ), tags as (
     select z.tag,count(*) posts from recent p cross join lateral unnest(p.tags) z(tag) group by z.tag order by posts desc,z.tag limit 20
   ) select jsonb_build_object('posts',coalesce((select jsonb_agg(to_jsonb(x)-'tags' order by x.score desc,x.created_at desc,x.id) from ranked x),'[]'::jsonb),'tags',coalesce((select jsonb_agg(to_jsonb(t) order by t.posts desc,t.tag) from tags t),'[]'::jsonb)));
 end if;
 more:=jsonb_array_length(rows)>lim;
 if more then rows:=rows-lim;end if;
 return jsonb_build_object('items',rows,'more',more);
end $$;

create or replace function vuk_priv_private.search_post_317(p_id text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); result jsonb;
begin
 if p_id is null or length(p_id)>150 then raise exception 'VUK_SEARCH_INPUT';end if;
 select to_jsonb(p) into result from public.vuk_posts p where p.id=p_id and p.type in ('post','video')
 and vuk_priv_private.rec_available_313(a,p.id,p.handle,true);
 return result;
end $$;
create or replace function public.vuk_search_317(p_mode text,p_query text,p_region text,p_offset integer default 0,p_limit integer default 24) returns jsonb
language sql stable security invoker set search_path='' as $$ select vuk_priv_private.search_317(p_mode,p_query,p_region,p_offset,p_limit) $$;
create or replace function public.vuk_search_post_317(p_id text) returns jsonb
language sql stable security invoker set search_path='' as $$ select vuk_priv_private.search_post_317(p_id) $$;
revoke all on function vuk_priv_private.search_terms_317(text,text),vuk_priv_private.search_region_317(text,text,text),vuk_priv_private.search_317(text,text,text,integer,integer),vuk_priv_private.search_post_317(text),public.vuk_search_317(text,text,text,integer,integer),public.vuk_search_post_317(text) from public,anon,authenticated;
grant execute on function vuk_priv_private.search_317(text,text,text,integer,integer),vuk_priv_private.search_post_317(text),public.vuk_search_317(text,text,text,integer,integer),public.vuk_search_post_317(text) to authenticated;
