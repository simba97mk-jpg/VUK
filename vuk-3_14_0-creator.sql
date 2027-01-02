-- VUK 3.14.0: creator features, consent-based links and server-side scheduling.
create table vuk_priv_private.cp_pins_314 (
 actor uuid not null references auth.users(id) on delete cascade,
 post_id text not null references public.vuk_posts(id) on delete cascade,
 created_at timestamptz not null default now(),primary key(actor,post_id)
);
create table vuk_priv_private.cp_links_314 (
 id uuid primary key default gen_random_uuid(),
 post_id text not null references public.vuk_posts(id) on delete cascade,
 target_id uuid not null references auth.users(id) on delete cascade,
 kind text not null check(kind in ('collab','tag')),
 status text not null default 'pending' check(status in ('pending','accepted')),
 photo_index int not null default -1 check(photo_index between -1 and 9),
 photo_url text,x numeric,y numeric,
 created_at timestamptz not null default now(),
 check((kind='collab' and photo_index=-1 and photo_url is null and x is null and y is null) or
       (kind='tag' and photo_index>=0 and photo_url is not null and x between 0 and 100 and y between 0 and 100)),
 unique(post_id,target_id,kind,photo_index)
);
create unique index cp_one_collab_314 on vuk_priv_private.cp_links_314(post_id) where kind='collab';
create index cp_links_target_314 on vuk_priv_private.cp_links_314(target_id,status);
create index cp_pins_post_314 on vuk_priv_private.cp_pins_314(post_id);
create table vuk_priv_private.cp_folders_314 (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 name text not null check(char_length(name) between 1 and 60),created_at timestamptz not null default now(),unique(owner_id,name)
);
create table vuk_priv_private.cp_items_314 (
 folder_id uuid not null references vuk_priv_private.cp_folders_314(id) on delete cascade,
 post_id text not null references public.vuk_posts(id) on delete cascade,
 created_at timestamptz not null default now(),primary key(folder_id,post_id)
);
create index cp_items_post_314 on vuk_priv_private.cp_items_314(post_id);
create table vuk_priv_private.cp_queue_314 (
 post_id text primary key, owner_id uuid not null references auth.users(id) on delete cascade,
 payload jsonb not null, publish_at timestamptz not null, status text not null default 'pending' check(status in ('pending','published','cancelled','failed')),
 created_at timestamptz not null default now(), finished_at timestamptz, error text
);
create index cp_due_314 on vuk_priv_private.cp_queue_314(publish_at) where status='pending';
create index cp_queue_owner_314 on vuk_priv_private.cp_queue_314(owner_id,created_at desc);
alter table public.vuk_stories add column if not exists sticker_314 jsonb;
grant select(sticker_314),insert(sticker_314) on public.vuk_stories to authenticated;
create table vuk_priv_private.cp_story_answers_314 (
 story_id text not null references public.vuk_stories(id) on delete cascade,
 actor uuid not null references auth.users(id) on delete cascade,
 choice int,answer text,created_at timestamptz not null default now(),
 primary key(story_id,actor)
);
do $$declare t text;begin
 foreach t in array array['cp_pins_314','cp_links_314','cp_folders_314','cp_items_314','cp_queue_314','cp_story_answers_314'] loop
 execute format('alter table vuk_priv_private.%I enable row level security',t);
 execute format('revoke all on vuk_priv_private.%I from public,anon,authenticated',t);
 end loop;end $$;

-- Decode existing gallery encoding and reject malformed/malicious references.
create function vuk_priv_private.cp_media_314(value text) returns text[]
language plpgsql immutable set search_path='' as $$
declare out_urls text[]; extras jsonb;
begin
 if value is null or value='' then return '{}'::text[];end if;
 if length(value)>65536 then raise exception 'VUK_CP_MEDIA';end if;
 out_urls:=array[split_part(value,'#vuk-gallery=',1)];
 if position('#vuk-gallery=' in value)>0 then
 extras:=vuk_priv_private.media_decode_391(substr(value,position('#vuk-gallery=' in value)+13))::jsonb;
 if jsonb_typeof(extras) is distinct from 'array' or jsonb_array_length(extras)>9 then raise exception 'VUK_CP_MEDIA';end if;
 out_urls:=out_urls||array(select jsonb_array_elements_text(extras));
 end if;
 return out_urls;
exception when others then return '{}'::text[];
end $$;
create function vuk_priv_private.cp_link_visible_314(l vuk_priv_private.cp_links_314,p public.vuk_posts) returns boolean
language sql stable security definer set search_path='' as $$
 select coalesce(vuk_priv_private.content_visible(p.handle,false) and not vuk_priv_private.blocked_pair(vuk_priv_private.id_for(p.handle),l.target_id) and
 (l.kind='collab' or (vuk_priv_private.cp_media_314(p.image))[l.photo_index+1]=l.photo_url),false)
$$;
create function vuk_priv_private.cp_mention_allowed_314(a uuid,b uuid,me text,them text) returns boolean
language sql stable security definer set search_path='' as $$
 select a<>b and not vuk_priv_private.blocked_pair(a,b) and vuk_priv_private.profile_visible(them)
 and (not coalesce((select is_private from vuk_priv_private.settings where user_id=a),false) or vuk_priv_private.follows(them,me))
 and (case coalesce((select mentions from vuk_priv_private.comm_settings_392 where user_id=b),'all')
 when 'nobody' then false when 'followers' then vuk_priv_private.follows(me,them)
 when 'following' then vuk_priv_private.follows(them,me) else true end)
$$;
create function vuk_priv_private.cp_meta_314(p_ids text[]) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();
begin
 if cardinality(p_ids)>200 then raise exception 'VUK_CP_LIMIT';end if;
 return (select coalesce(jsonb_object_agg(p.id,jsonb_build_object(
 'pinned',exists(select 1 from vuk_priv_private.cp_pins_314 n join vuk_post_private.owners o on o.post_id=n.post_id and o.owner_id=n.actor where n.post_id=p.id),
 'links',coalesce((select jsonb_agg(jsonb_build_object('id',l.id,'kind',l.kind,'handle',u.handle,'name',u.name,'photo',l.photo_index,'x',l.x,'y',l.y) order by l.created_at)
 from vuk_priv_private.cp_links_314 l join public.vuk_users u on u.auth_user_id=l.target_id
 where l.post_id=p.id and l.status='accepted' and vuk_priv_private.profile_visible(u.handle) and vuk_priv_private.cp_link_visible_314(l,p)),'[]'::jsonb)
 )),'{}'::jsonb) from public.vuk_posts p where p.id=any(p_ids) and vuk_priv_private.content_visible(p.handle,false));
end $$;
create function vuk_priv_private.cp_profile_314(p_handle text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); b uuid:=vuk_priv_private.id_for(p_handle);
begin
 if b is null or not vuk_priv_private.content_visible(p_handle,false) then return '[]'::jsonb;end if;
 return (select coalesce(jsonb_agg(to_jsonb(q.post) order by q.pin_date desc nulls last,q.created desc nulls last,q.id),'[]'::jsonb) from (
 select p post,p.created_at created,p.id,n.created_at pin_date from public.vuk_posts p
 left join vuk_priv_private.cp_pins_314 n on n.post_id=p.id and n.actor=b
 where (lower(p.handle)=lower(p_handle) or exists(select 1 from vuk_priv_private.cp_links_314 l where l.post_id=p.id and l.target_id=b and l.kind='collab' and l.status='accepted' and vuk_priv_private.cp_link_visible_314(l,p)))
 and vuk_priv_private.content_visible(p.handle,false)
 order by n.created_at desc nulls last,p.created_at desc nulls last,p.id limit 100) q);
end $$;
create function vuk_priv_private.cp_pin_314(p_post text,p_on boolean) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor();
begin
 if p_on is null or not vuk_post_private.owns_post(p_post) then raise exception 'VUK_CP_ACCESS';end if;
 perform pg_advisory_xact_lock(hashtextextended(a::text,3141));
 if p_on then
 if not exists(select 1 from vuk_priv_private.cp_pins_314 where actor=a and post_id=p_post) and (select count(*) from vuk_priv_private.cp_pins_314 where actor=a)>=3 then raise exception 'VUK_CP_PIN_LIMIT';end if;
 insert into vuk_priv_private.cp_pins_314(actor,post_id) values(a,p_post) on conflict do nothing;
 else delete from vuk_priv_private.cp_pins_314 where actor=a and post_id=p_post;end if;
 return p_on;
end $$;
create function vuk_priv_private.cp_links_list_314(p_post text default null) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311();
begin
 return (select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at desc),'[]'::jsonb) from (
 select l.id,l.post_id,p.handle as author,p.author as author_name,u.handle as target,u.name as target_name,l.kind,l.status,l.photo_index,l.x,l.y,l.created_at,
 (l.target_id=a) incoming,vuk_priv_private.cp_link_visible_314(l,p) accessible
 from vuk_priv_private.cp_links_314 l join public.vuk_posts p on p.id=l.post_id join public.vuk_users u on u.auth_user_id=l.target_id
 where (p_post is null and l.target_id=a or p_post=l.post_id and vuk_post_private.owns_post(p_post))
 -- An incoming request whose author is blocked/private is only withdrawable; omit its content.
 order by l.created_at desc limit 100) q);
end $$;
create function vuk_priv_private.cp_link_action_314(p_action text,p_post text,p_handle text,p_kind text,p_id uuid,p_photo int,p_x numeric,p_y numeric) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.assert_actor(); me text:=vuk_priv_private.actor_handle(); b uuid; them text;p public.vuk_posts%rowtype;l vuk_priv_private.cp_links_314%rowtype; media text;
begin
 if p_action='request' then
 if not vuk_post_private.owns_post(p_post) then raise exception 'VUK_CP_ACCESS';end if;
 select * into p from public.vuk_posts where id=p_post;
 select auth_user_id,handle into b,them from public.vuk_users where lower(handle)=lower(trim(leading '@' from trim(p_handle))) limit 1;
 if b is null or not vuk_priv_private.cp_mention_allowed_314(a,b,me,them) then raise exception 'VUK_CP_TARGET';end if;
 perform pg_advisory_xact_lock(hashtextextended(p_post,3142));
 if (select count(*) from vuk_priv_private.cp_links_314 where post_id=p_post)>=21 then raise exception 'VUK_CP_LIMIT';end if;
 if p_kind='collab' then
 if exists(select 1 from vuk_priv_private.cp_links_314 where post_id=p_post and kind='collab' and target_id<>b) then raise exception 'VUK_CP_COLLAB_LIMIT';end if;
 insert into vuk_priv_private.cp_links_314(post_id,target_id,kind) values(p_post,b,'collab') on conflict do nothing;
 elsif p_kind='tag' and p.type='post' and p_photo between 0 and 9 and p_x between 0 and 100 and p_y between 0 and 100 then
 media:=(vuk_priv_private.cp_media_314(p.image))[p_photo+1];
 if media is null or media~*'\.(mp4|mov|webm)(\?|$)' then raise exception 'VUK_CP_MEDIA';end if;
 insert into vuk_priv_private.cp_links_314(post_id,target_id,kind,photo_index,photo_url,x,y) values(p_post,b,'tag',p_photo,media,round(p_x,2),round(p_y,2)) on conflict do nothing;
 else raise exception 'VUK_CP_INPUT';end if;
 return true;
 end if;
 select * into l from vuk_priv_private.cp_links_314 where id=p_id for update;
 if not found then raise exception 'VUK_CP_ACCESS';end if;
 if p_action='accept' and l.target_id=a and l.status='pending' then
 select * into p from public.vuk_posts where id=l.post_id;
 if not vuk_priv_private.cp_link_visible_314(l,p)
 or vuk_priv_private.blocked_pair(a,vuk_priv_private.id_for(p.handle)) then raise exception 'VUK_CP_ACCESS';end if;
 update vuk_priv_private.cp_links_314 set status='accepted' where id=l.id;
 elsif p_action='remove' and (l.target_id=a or vuk_post_private.owns_post(l.post_id)) then
 delete from vuk_priv_private.cp_links_314 where id=l.id;
 else raise exception 'VUK_CP_ACCESS';end if;
 return true;
end $$;

-- Private collections. User can save existing visible posts independently of old local bookmarks.
create function vuk_priv_private.cp_collections_314(p_action text,p_folder uuid,p_name text,p_post text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); folder uuid;
begin
 if p_action not in ('list','posts','create','rename','delete','add','remove') then raise exception 'VUK_CP_INPUT';end if;
 if p_action not in ('list','posts') then perform vuk_priv_private.assert_actor();perform pg_advisory_xact_lock(hashtextextended(a::text,3143));end if;
 if p_action not in ('list','create') and not exists(select 1 from vuk_priv_private.cp_folders_314 f where f.id=p_folder and f.owner_id=a) then raise exception 'VUK_CP_ACCESS';end if;
 if p_action='posts' then
 return (select coalesce(jsonb_agg(to_jsonb(q.post) order by q.created_at desc),'[]'::jsonb) from (
 select p post,i.created_at from vuk_priv_private.cp_items_314 i join public.vuk_posts p on p.id=i.post_id where i.folder_id=p_folder and vuk_priv_private.content_visible(p.handle,false) order by i.created_at desc limit 500)q);
 elsif p_action='create' then
 if (select count(*) from vuk_priv_private.cp_folders_314 where owner_id=a)>=30 or char_length(btrim(coalesce(p_name,''))) not between 1 and 60 then raise exception 'VUK_CP_FOLDER';end if;
 insert into vuk_priv_private.cp_folders_314(owner_id,name) values(a,btrim(p_name)) on conflict(owner_id,name) do nothing;
 elsif p_action='rename' then
 if char_length(btrim(coalesce(p_name,''))) not between 1 and 60 then raise exception 'VUK_CP_FOLDER';end if;
 update vuk_priv_private.cp_folders_314 set name=btrim(p_name) where id=p_folder and owner_id=a;
 elsif p_action='delete' then delete from vuk_priv_private.cp_folders_314 where id=p_folder and owner_id=a;
 elsif p_action='add' then
 if not exists(select 1 from public.vuk_posts where id=p_post and vuk_priv_private.content_visible(handle,false)) then raise exception 'VUK_CP_ACCESS';end if;
 if (select count(*) from vuk_priv_private.cp_items_314 where folder_id=p_folder)>=500 then raise exception 'VUK_CP_LIMIT';end if;
 insert into vuk_priv_private.cp_items_314(folder_id,post_id) values(p_folder,p_post) on conflict do nothing;
 elsif p_action='remove' then delete from vuk_priv_private.cp_items_314 where folder_id=p_folder and post_id=p_post;
 end if;
 return (select coalesce(jsonb_agg(jsonb_build_object('id',f.id,'name',f.name,'count',(select count(*) from vuk_priv_private.cp_items_314 i join public.vuk_posts p on p.id=i.post_id where i.folder_id=f.id and vuk_priv_private.content_visible(p.handle,false)),'contains',exists(select 1 from vuk_priv_private.cp_items_314 i where i.folder_id=f.id and i.post_id=p_post)) order by f.created_at desc),'[]'::jsonb) from vuk_priv_private.cp_folders_314 f where f.owner_id=a);
end $$;

-- Validate controlled sticker content at insert, before it becomes visible.
create function vuk_priv_private.cp_sticker_guard_314() returns trigger language plpgsql security definer set search_path='' as $$
declare d jsonb:=new.sticker_314; q text; opts jsonb;
begin
 if d is null then return new;end if;
 q:=btrim(coalesce(d->>'question',''));
 if jsonb_typeof(d) is distinct from 'object' or char_length(q) not between 1 and 120 or coalesce(d->>'kind','') not in ('poll','question') then raise exception 'VUK_CP_STICKER';end if;
 if d->>'kind'='poll' then
 if jsonb_typeof(d->'options') is distinct from 'array' or jsonb_array_length(d->'options')<>2
 or exists(select 1 from jsonb_array_elements(d->'options') e where jsonb_typeof(e) is distinct from 'string' or char_length(btrim(e#>>'{}')) not between 1 and 60) then raise exception 'VUK_CP_STICKER';end if;
 select jsonb_agg(btrim(e#>>'{}') order by ord) into opts from jsonb_array_elements(d->'options') with ordinality t(e,ord);
 new.sticker_314:=jsonb_build_object('kind','poll','question',q,'options',opts);
 else new.sticker_314:=jsonb_build_object('kind','question','question',q);end if;
 return new;
end $$;
create trigger cp_sticker_guard_314 before insert on public.vuk_stories for each row execute function vuk_priv_private.cp_sticker_guard_314();
create function vuk_priv_private.cp_story_314(p_story text,p_action text,p_choice int,p_answer text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); me text:=vuk_priv_private.actor_handle(); s public.vuk_stories%rowtype; own boolean; mine vuk_priv_private.cp_story_answers_314%rowtype; result jsonb;
begin
 select * into s from public.vuk_stories where id=p_story;
 if not found or s.sticker_314 is null then return null;end if;
 own:=lower(me)=lower(s.handle);
 if not own and (s.expires_at<=now() or not vuk_priv_private.content_visible(s.handle,true)) then raise exception 'VUK_CP_ACCESS';end if;
 if p_action='send' then
 perform vuk_priv_private.assert_actor();
 if own or s.expires_at<=now() or not vuk_priv_private.permitted(s.handle,'story') then raise exception 'VUK_CP_ACCESS';end if;
 if s.sticker_314->>'kind'='poll' and p_choice in (0,1) then
 insert into vuk_priv_private.cp_story_answers_314(story_id,actor,choice) values(p_story,a,p_choice) on conflict(story_id,actor) do nothing;
 elsif s.sticker_314->>'kind'='question' and char_length(btrim(coalesce(p_answer,''))) between 1 and 300 then
 insert into vuk_priv_private.cp_story_answers_314(story_id,actor,answer) values(p_story,a,btrim(p_answer)) on conflict(story_id,actor) do nothing;
 else raise exception 'VUK_CP_INPUT';end if;
 elsif p_action<>'get' then raise exception 'VUK_CP_INPUT';end if;
 select * into mine from vuk_priv_private.cp_story_answers_314 where story_id=p_story and actor=a;
 result:=jsonb_build_object('sticker',s.sticker_314,'owner',own,'mine_choice',mine.choice,'answered',mine.actor is not null,'can_send',not own and s.expires_at>now() and vuk_priv_private.permitted(s.handle,'story'));
 if own or mine.actor is not null then
 result:=result||jsonb_build_object('counts',jsonb_build_array((select count(*) from vuk_priv_private.cp_story_answers_314 where story_id=p_story and choice=0),(select count(*) from vuk_priv_private.cp_story_answers_314 where story_id=p_story and choice=1)));
 end if;
 if own and s.sticker_314->>'kind'='question' then
 result:=result||jsonb_build_object('answers',coalesce((select jsonb_agg(to_jsonb(q) order by q.created_at desc) from (
 select u.handle,u.name,r.answer,r.created_at from vuk_priv_private.cp_story_answers_314 r join public.vuk_users u on u.auth_user_id=r.actor where r.story_id=p_story and r.answer is not null and vuk_priv_private.profile_visible(u.handle) order by r.created_at desc limit 100) q),'[]'::jsonb));
 end if;
 return result;
end $$;

-- Scheduling uses only uploader-owned files and applies the normal post triggers
-- under the verified creator's identity at execution time.
create function vuk_priv_private.cp_validate_post_314(a uuid,d jsonb) returns void
language plpgsql stable security definer set search_path='' as $$
declare u text; path text; links text[];
begin
 if jsonb_typeof(d) is distinct from 'object' or coalesce(d->>'id','')!~'^[A-Za-z0-9_-]{1,100}$'
 or coalesce(d->>'type','') not in ('post','video') or char_length(coalesce(d->>'text',''))>20000
 or char_length(coalesce(d->>'region','')) not between 1 and 100 or char_length(coalesce(d->>'music',''))>200 then raise exception 'VUK_CP_INPUT';end if;
 links:=vuk_priv_private.cp_media_314(d->>'image');
 if coalesce(d->>'image','')<>'' and cardinality(links)=0 then raise exception 'VUK_CP_MEDIA';end if;
 if d->>'type'='video' and cardinality(links)<>1 or cardinality(links)=0 and btrim(coalesce(d->>'text',''))='' and (d->'poll' is null or d->'poll'='null'::jsonb) then raise exception 'VUK_CP_INPUT';end if;
 foreach u in array links loop
 path:=vuk_priv_private.media_path_391(u);
 if path is null or not exists(select 1 from storage.objects o where o.bucket_id='vuk_media' and o.name=path and o.owner_id=a::text) then raise exception 'VUK_CP_MEDIA';end if;
 end loop;
 if d->'poll' is not null and d->'poll'<>'null'::jsonb then
 if jsonb_typeof(d->'poll'->'options') is distinct from 'array' or jsonb_array_length(d->'poll'->'options') not between 2 and 6
 or exists(select 1 from jsonb_array_elements(d->'poll'->'options') e where char_length(btrim(coalesce(e->>'text',''))) not between 1 and 300) then raise exception 'VUK_CP_POLL';end if;
 end if;
end $$;
create function vuk_priv_private.cp_schedule_314(p_action text,p_post text,p_at timestamptz,p_payload jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=vuk_priv_private.group_actor_311(); oldrow vuk_priv_private.cp_queue_314%rowtype;
begin
 if p_action='add' then
 perform vuk_priv_private.assert_actor();
 if p_payload->>'id' is distinct from p_post then raise exception 'VUK_CP_INPUT';end if;
 perform pg_advisory_xact_lock(hashtextextended(a::text,3144));
 select * into oldrow from vuk_priv_private.cp_queue_314 where post_id=p_post;
 if found then
 if oldrow.owner_id=a and oldrow.payload=p_payload and oldrow.publish_at=p_at and oldrow.status in ('pending','published') then return jsonb_build_object('ok',true,'status',oldrow.status);end if;
 raise exception 'VUK_CP_DUPLICATE';end if;
 if p_at is null or p_at<now()+interval '1 minute' or p_at>now()+interval '90 days' or (select count(*) from vuk_priv_private.cp_queue_314 where owner_id=a and status='pending')>=30 then raise exception 'VUK_CP_SCHEDULE_TIME';end if;
 if exists(select 1 from public.vuk_posts where id=p_post) then raise exception 'VUK_CP_DUPLICATE';end if;
 perform vuk_priv_private.cp_validate_post_314(a,p_payload);
 insert into vuk_priv_private.cp_queue_314(post_id,owner_id,publish_at,payload) values(p_post,a,p_at,p_payload);
 return jsonb_build_object('ok',true,'status','pending');
 elsif p_action='cancel' then
 update vuk_priv_private.cp_queue_314 set status='cancelled',finished_at=now() where post_id=p_post and owner_id=a and status in ('pending','failed');
 if not found then raise exception 'VUK_CP_ACCESS';end if;
 elsif p_action<>'list' then raise exception 'VUK_CP_INPUT';end if;
 return (select coalesce(jsonb_agg(to_jsonb(q) order by q.publish_at desc),'[]'::jsonb) from (
 select post_id,publish_at,status,error,left(payload->>'text',180) excerpt,payload->>'type' type
 from vuk_priv_private.cp_queue_314 where owner_id=a order by (status='pending') desc,publish_at desc limit 60) q);
end $$;
create function vuk_priv_private.cp_publish_due_314() returns int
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
 insert into public.vuk_posts(id,type,author,handle,city,region,color,grad,music,text,image,poll)
 values(job.post_id,d->>'type',creator.name,creator.handle,creator.city,d->>'region','#0057B7','linear-gradient(160deg,#0057B7 0%,#091529 60%,#000000 100%)',coalesce(d->>'music',''),coalesce(d->>'text',''),d->>'image',nullif(d->'poll','null'::jsonb));
 update vuk_priv_private.cp_queue_314 set status='published',finished_at=now(),error=null where post_id=job.post_id;n:=n+1;
 exception when others then
 err:=case when sqlerrm like 'VUK_CP_MEDIA%' then 'Медіафайл недоступний' when sqlerrm like 'VUK_ACCOUNT_RESTRICTED%' then 'Акаунт обмежено' when sqlerrm like 'VUK_COMM_MENTION%' then 'Змінилися дозволи на позначення' else 'Не вдалося опублікувати' end;
 update vuk_priv_private.cp_queue_314 set status='failed',finished_at=now(),error=err where post_id=job.post_id;
 end;
 perform set_config('request.jwt.claim.sub','',true);perform set_config('request.jwt.claims','{}',true);
 end loop;
 return n;
end $$;
-- Narrow, authenticated RPC wrappers; private helpers have no client grants.
create function public.vuk_cp_meta_314(p_ids text[]) returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.cp_meta_314(p_ids)$$;
create function public.vuk_cp_profile_314(p_handle text) returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.cp_profile_314(p_handle)$$;
create function public.vuk_cp_pin_314(p_post text,p_on boolean) returns boolean language sql security invoker set search_path='' as $$select vuk_priv_private.cp_pin_314(p_post,p_on)$$;
create function public.vuk_cp_links_314(p_post text default null) returns jsonb language sql stable security invoker set search_path='' as $$select vuk_priv_private.cp_links_list_314(p_post)$$;
create function public.vuk_cp_link_action_314(p_action text,p_post text default null,p_handle text default null,p_kind text default null,p_id uuid default null,p_photo int default null,p_x numeric default null,p_y numeric default null) returns boolean language sql security invoker set search_path='' as $$select vuk_priv_private.cp_link_action_314(p_action,p_post,p_handle,p_kind,p_id,p_photo,p_x,p_y)$$;
create function public.vuk_cp_collections_314(p_action text,p_folder uuid default null,p_name text default null,p_post text default null) returns jsonb language sql security invoker set search_path='' as $$select vuk_priv_private.cp_collections_314(p_action,p_folder,p_name,p_post)$$;
create function public.vuk_cp_story_314(p_story text,p_action text default 'get',p_choice int default null,p_answer text default null) returns jsonb language sql security invoker set search_path='' as $$select vuk_priv_private.cp_story_314(p_story,p_action,p_choice,p_answer)$$;
create function public.vuk_cp_schedule_314(p_action text,p_post text default null,p_at timestamptz default null,p_payload jsonb default null) returns jsonb language sql security invoker set search_path='' as $$select vuk_priv_private.cp_schedule_314(p_action,p_post,p_at,p_payload)$$;
do $$declare f record;begin
 for f in select p.oid::regprocedure sig,n.nspname,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace where (n.nspname='public' and p.proname like 'vuk_cp_%_314') or (n.nspname='vuk_priv_private' and p.proname like 'cp_%_314') loop
 execute format('revoke all on function %s from public,anon,authenticated',f.sig);
 if f.nspname='public' or f.proname in ('cp_meta_314','cp_profile_314','cp_pin_314','cp_links_list_314','cp_link_action_314','cp_collections_314','cp_story_314','cp_schedule_314') then
 execute format('grant execute on function %s to authenticated',f.sig);
 end if;
 end loop;end $$;
select cron.schedule('vuk-scheduled-posts-314','* * * * *','select vuk_priv_private.cp_publish_due_314()');
