-- VUK 3.18.0 — licensed soundtrack metadata for posts and reels.
alter table public.vuk_posts add column if not exists soundtrack jsonb;
create table if not exists vuk_priv_private.music_scope_318(
 track_id text primary key references public.vuk_music_tracks(id) on delete cascade,
 posts boolean not null default false,
 reels boolean not null default false,
 seconds integer not null default 15 check(seconds between 1 and 60),
 rights_reference text not null check(length(rights_reference) between 5 and 2000),
 reviewed_by uuid not null,
 updated_at timestamptz not null default now()
);
alter table vuk_priv_private.music_scope_318 enable row level security;
revoke all on vuk_priv_private.music_scope_318 from public,anon,authenticated;
create index if not exists vuk_posts_sound_ref_318 on public.vuk_posts ((soundtrack->>'ref'),created_at desc) where soundtrack is not null;
create or replace function vuk_priv_private.music_scope_set_318(p_ref text,p_posts boolean,p_reels boolean,p_seconds integer,p_rights text) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();
begin
 if not public.vuk_music_can_moderate() then raise exception 'VUK_MUSIC_ACCESS';end if;
 if p_ref is null or p_posts is null or p_reels is null or p_seconds is null or p_seconds not between 1 and 60 or length(btrim(coalesce(p_rights,''))) not between 5 and 2000 then raise exception 'VUK_MUSIC_FORMAT';end if;
 if not exists(select 1 from public.vuk_music_tracks where id=p_ref and approved) then raise exception 'VUK_MUSIC_UNAVAILABLE';end if;
 insert into vuk_priv_private.music_scope_318(track_id,posts,reels,seconds,rights_reference,reviewed_by)
 values(p_ref,p_posts,p_reels,p_seconds,btrim(p_rights),a)
 on conflict(track_id) do update set posts=excluded.posts,reels=excluded.reels,seconds=excluded.seconds,rights_reference=excluded.rights_reference,reviewed_by=a,updated_at=now();
 return true;
end $$;
create or replace function vuk_priv_private.music_validate_318(s jsonb,kind text,media text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare t record; pos numeric; vol numeric; orig numeric; span numeric;
begin
 if s is null or s='null'::jsonb then return null;end if;
 if jsonb_typeof(s)<>'object' or s->>'kind' is distinct from 'library' or length(s::text)>1500 or kind not in ('post','video') or coalesce(media,'')='' then raise exception 'VUK_MUSIC_FORMAT';end if;
 select x.id,x.title,x.artist,x.duration_seconds,m.seconds into t from public.vuk_music_tracks x join vuk_priv_private.music_scope_318 m on m.track_id=x.id
 where x.id=s->>'ref' and x.approved and (case kind when 'video' then m.reels else m.posts end);
 if not found then raise exception 'VUK_MUSIC_UNAVAILABLE';end if;
 if jsonb_typeof(s->'start') is distinct from 'number' or jsonb_typeof(s->'volume') is distinct from 'number' or jsonb_typeof(s->'original_volume') is distinct from 'number' or jsonb_typeof(s->'seconds') is distinct from 'number' then raise exception 'VUK_MUSIC_FORMAT';end if;
 pos:=(s->>'start')::numeric;vol:=(s->>'volume')::numeric;orig:=(s->>'original_volume')::numeric;span:=(s->>'seconds')::numeric;
 if pos<0 or pos>=t.duration_seconds or vol not between 0 and 100 or orig not between 0 and 100 or span<1 or span>least(t.seconds,case when kind='post' then 15 else 60 end) or pos+span>t.duration_seconds then raise exception 'VUK_MUSIC_FORMAT';end if;
 if kind='post' then orig:=0;end if;
 return jsonb_build_object('kind','library','ref',t.id,'title',left(t.title||' — '||t.artist,100),'start',pos,'seconds',span,'volume',vol,'original_volume',orig,'keep_original',orig>0);
end $$;
create or replace function vuk_priv_private.music_guard_post_318() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if TG_OP='INSERT' then new.soundtrack:=vuk_priv_private.music_validate_318(new.soundtrack,new.type,new.image);
 elsif new.soundtrack is distinct from old.soundtrack or (new.soundtrack is not null and (old.type is distinct from new.type or old.image is distinct from new.image)) then
   if new.soundtrack is not null and coalesce(new.image,'')='' then new.soundtrack:=null;
   else new.soundtrack:=vuk_priv_private.music_validate_318(new.soundtrack,new.type,new.image);end if;
 end if;
 if new.soundtrack is not null then new.music:=new.soundtrack->>'title';end if;
 return new;
end $$;
drop trigger if exists vuk_music_guard_post_318 on public.vuk_posts;
create trigger vuk_music_guard_post_318 before insert or update of soundtrack,type,image,music on public.vuk_posts for each row execute function vuk_priv_private.music_guard_post_318();
create or replace function vuk_priv_private.music_guard_queue_318() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 perform vuk_priv_private.music_validate_318(new.payload->'soundtrack',new.payload->>'type',new.payload->>'image');return new;
end $$;
drop trigger if exists vuk_music_guard_queue_318 on vuk_priv_private.cp_queue_314;
create trigger vuk_music_guard_queue_318 before insert or update of payload on vuk_priv_private.cp_queue_314 for each row execute function vuk_priv_private.music_guard_queue_318();
create or replace function vuk_priv_private.music_catalog_318(p_kind text,p_query text,p_offset int default 0,p_refs text[] default null) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); q text:=lower(btrim(coalesce(p_query,''))); rows jsonb; more boolean; mod boolean:=false;
begin
 if p_kind is null or p_kind not in ('post','video','all','admin') or length(q)>120 or coalesce(p_offset,0) not between 0 and 10000 or cardinality(p_refs)>200 then raise exception 'VUK_MUSIC_FORMAT';end if;
 if p_kind='admin' then mod:=public.vuk_music_can_moderate();if not mod then raise exception 'VUK_MUSIC_ACCESS';end if;end if;
 select coalesce(jsonb_agg(to_jsonb(t) order by t.uses desc,t.title,t.id),'[]'::jsonb) into rows from (
   select x.id,x.title,x.artist,x.duration_seconds,x.storage_path,coalesce(m.posts,false) posts,coalesce(m.reels,false) reels,coalesce(m.seconds,15) seconds,
     (select count(*) from public.vuk_posts p where p.soundtrack is not null and p.soundtrack->>'ref'=x.id and p.type in ('post','video')
       and (case when p.type='video' then coalesce(m.reels,false) else coalesce(m.posts,false) end)
       and vuk_priv_private.rec_available_313(a,p.id,p.handle,true)) uses
   from public.vuk_music_tracks x left join vuk_priv_private.music_scope_318 m on m.track_id=x.id
   where x.approved and (mod or case p_kind when 'post' then m.posts when 'video' then m.reels else m.posts or m.reels end)
     and (p_refs is null or x.id=any(p_refs)) and strpos(lower(x.title||' '||x.artist),q)>0
   order by uses desc,x.title,x.id offset coalesce(p_offset,0) limit 25
 ) t;
 more:=jsonb_array_length(rows)>24;if more then rows:=rows-24;end if;
 return jsonb_build_object('items',rows,'more',more);
end $$;
create or replace function vuk_priv_private.music_detail_318(p_ref text,p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); t jsonb; rows jsonb; more boolean;
begin
 if p_ref is null or length(p_ref)>60 or coalesce(p_offset,0) not between 0 and 10000 then raise exception 'VUK_MUSIC_FORMAT';end if;
 select jsonb_build_object('id',x.id,'title',x.title,'artist',x.artist,'duration_seconds',x.duration_seconds,'storage_path',x.storage_path,'posts',m.posts,'reels',m.reels,'seconds',m.seconds)
 into t from public.vuk_music_tracks x join vuk_priv_private.music_scope_318 m on m.track_id=x.id where x.id=p_ref and x.approved and (m.posts or m.reels);
 if t is null then return null;end if;
 select coalesce(jsonb_agg(to_jsonb(p) order by p.created_at desc nulls last,p.id),'[]'::jsonb) into rows from (
    select p.id,p.type,p.author,p.handle,left(p.text,180) excerpt,p.created_at
    from public.vuk_posts p where p.soundtrack is not null and p.soundtrack->>'ref'=p_ref and
       (case when p.type='video' then (t->>'reels')::boolean else (t->>'posts')::boolean end)
       and vuk_priv_private.rec_available_313(a,p.id,p.handle,true)
    order by p.created_at desc nulls last,p.id offset coalesce(p_offset,0) limit 25) p;
 more:=jsonb_array_length(rows)>24;if more then rows:=rows-24;end if;
 return jsonb_build_object('track',t,'items',rows,'more',more);
end $$;
create or replace function public.vuk_music_scope_set_318(p_ref text,p_posts boolean,p_reels boolean,p_seconds integer,p_rights text) returns boolean
language sql security invoker set search_path='' as $$ select vuk_priv_private.music_scope_set_318(p_ref,p_posts,p_reels,p_seconds,p_rights) $$;
create or replace function public.vuk_music_catalog_318(p_kind text,p_query text,p_offset integer default 0,p_refs text[] default null) returns jsonb
language sql stable security invoker set search_path='' as $$ select vuk_priv_private.music_catalog_318(p_kind,p_query,p_offset,p_refs) $$;
create or replace function public.vuk_music_detail_318(p_ref text,p_offset integer default 0) returns jsonb
language sql stable security invoker set search_path='' as $$ select vuk_priv_private.music_detail_318(p_ref,p_offset) $$;
revoke all on function vuk_priv_private.music_scope_set_318(text,boolean,boolean,integer,text),vuk_priv_private.music_validate_318(jsonb,text,text),vuk_priv_private.music_guard_post_318(),vuk_priv_private.music_guard_queue_318(),vuk_priv_private.music_catalog_318(text,text,integer,text[]),vuk_priv_private.music_detail_318(text,integer),public.vuk_music_scope_set_318(text,boolean,boolean,integer,text),public.vuk_music_catalog_318(text,text,integer,text[]),public.vuk_music_detail_318(text,integer) from public,anon,authenticated;
grant execute on function vuk_priv_private.music_scope_set_318(text,boolean,boolean,integer,text),vuk_priv_private.music_catalog_318(text,text,integer,text[]),vuk_priv_private.music_detail_318(text,integer),public.vuk_music_scope_set_318(text,boolean,boolean,integer,text),public.vuk_music_catalog_318(text,text,integer,text[]),public.vuk_music_detail_318(text,integer) to authenticated;

create or replace function vuk_priv_private.cp_publish_due_314() returns int
language plpgsql security definer set search_path='' as $$
declare job vuk_priv_private.cp_queue_314%rowtype; creator public.vuk_users%rowtype; d jsonb; n int:=0; err text;
begin
 -- This entrypoint is never granted to API roles; only the database cron owner invokes it.
 for job in select * from vuk_priv_private.cp_queue_314 where status='pending' and publish_at<=now() order by publish_at limit 20 for update skip locked loop
 begin
 select * into creator from public.vuk_users where auth_user_id=job.owner_id;
 if not found then raise exception 'VUK_CP_ACTOR';end if;
 perform set_config('request.jwt.claim.sub',job.owner_id::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',job.owner_id,'role','authenticated')::text,true);
 perform vuk_priv_private.assert_actor();
 d:=job.payload;perform vuk_priv_private.cp_validate_post_314(job.owner_id,d);
 if exists(select 1 from public.vuk_posts where id=job.post_id) then raise exception 'VUK_CP_DUPLICATE';end if;
 insert into public.vuk_posts(id,type,author,handle,city,region,color,grad,music,text,image,poll,soundtrack)
 values(job.post_id,d->>'type',creator.name,creator.handle,creator.city,d->>'region','#0057B7','linear-gradient(160deg,#0057B7 0%,#091529 60%,#000000 100%)',coalesce(d->>'music',''),coalesce(d->>'text',''),d->>'image',nullif(d->'poll','null'::jsonb),nullif(d->'soundtrack','null'::jsonb));
 update vuk_priv_private.cp_queue_314 set status='published',finished_at=now(),error=null where post_id=job.post_id;n:=n+1;
 exception when others then
 err:=case when sqlerrm like 'VUK_CP_MEDIA%' then 'Медіафайл недоступний' when sqlerrm like 'VUK_ACCOUNT_RESTRICTED%' then 'Акаунт обмежено' when sqlerrm like 'VUK_COMM_MENTION%' then 'Змінилися дозволи на позначення' when sqlerrm like 'VUK_MUSIC%' then 'Дозвіл на музику недоступний' else 'Не вдалося опублікувати' end;
 update vuk_priv_private.cp_queue_314 set status='failed',finished_at=now(),error=err where post_id=job.post_id;
 end;
 perform set_config('request.jwt.claim.sub','',true);perform set_config('request.jwt.claims','{}',true);
 end loop;
 return n;
end $$;
grant insert (soundtrack) on public.vuk_posts to authenticated;
