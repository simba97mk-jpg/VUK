-- VUK 3.9.1: stage authorization BEFORE changing the bucket visibility.
-- Existing object keys and DB URLs remain unchanged. Only rendering uses signed URLs.
-- The bucket must be made private after the compatible client is published.
create or replace function vuk_priv_private.media_decode_391(value text)
returns text language plpgsql immutable strict set search_path='' as $$
declare i int:=1; b bytea:=''::bytea; c text;
begin
 if length(value)>65536 then return null; end if;
 if position('%' in value)=0 then return value;end if;
 while i<=length(value) loop
   c:=substr(value,i,1);
   if c='%' then
     if substr(value,i+1,2)!~'^[0-9a-fA-F]{2}$' then return null; end if;
     b:=b||decode(substr(value,i+1,2),'hex'); i:=i+3;
   else b:=b||convert_to(c,'UTF8'); i:=i+1; end if;
 end loop;
 return convert_from(b,'UTF8');
exception when others then return null;
end $$;
create or replace function vuk_priv_private.media_path_391(value text)
returns text language sql immutable strict set search_path='' as $$
 select case when starts_with(value,'https://kiltyqfpoyhfdbahexfv.supabase.co/storage/v1/object/public/vuk_media/')
 and value not like '%?%' and value not like '%#%'
 then vuk_priv_private.media_decode_391(substr(value,length('https://kiltyqfpoyhfdbahexfv.supabase.co/storage/v1/object/public/vuk_media/')+1)) end
$$;
create or replace function vuk_priv_private.media_single_391(value text,object_path text)
returns boolean language sql immutable strict set search_path='' as $$
 select coalesce(p=object_path or (p ~ '^(posts|videos)/vuk33_[a-zA-Z0-9_]+_full\.[a-zA-Z0-9]+$'
  and regexp_replace(p,'_full\.[a-zA-Z0-9]+$','_preview')=object_path),false)
 from (select vuk_priv_private.media_path_391(value) p) x
$$;
create or replace function vuk_priv_private.media_reference_391(value text,object_path text)
returns boolean language plpgsql immutable strict set search_path='' as $$
declare extras jsonb; u text; first_value text;
begin
 if length(value)>65536 then return false;end if;
 first_value:=split_part(value,'#vuk-gallery=',1);
 if vuk_priv_private.media_single_391(first_value,object_path) then return true;end if;
 if position('#vuk-gallery=' in value)=0 then return false;end if;
 extras:=vuk_priv_private.media_decode_391(substr(value,position('#vuk-gallery=' in value)+13))::jsonb;
 if jsonb_typeof(extras)<>'array' or jsonb_array_length(extras)>9 then return false;end if;
 for u in select jsonb_array_elements_text(extras) loop
  if vuk_priv_private.media_single_391(u,object_path) then return true;end if;
 end loop;
 return false;
exception when others then return false;
end $$;
-- The three historical avatars have no Storage owner. Bind only pre-existing
-- avatar references to their actual profile, never to a caller-provided URL.
create table if not exists vuk_priv_private.media_legacy_avatar_391(
 path text not null, handle text not null, primary key(path,handle)
);
alter table vuk_priv_private.media_legacy_avatar_391 enable row level security;
revoke all on vuk_priv_private.media_legacy_avatar_391 from public,anon,authenticated;
insert into vuk_priv_private.media_legacy_avatar_391(path,handle)
select o.name,u.handle from storage.objects o join public.vuk_users u
on vuk_priv_private.media_path_391(u.avatar)=o.name
where o.bucket_id='vuk_media' and o.owner_id is null and o.name like 'avatars/%'
on conflict do nothing;
-- A signed link may be issued only to an authenticated profile, the uploader,
-- or a viewer currently entitled to the exact referencing row.
-- The uploader identity is verified against the Storage owner; inserting a
-- reference to another person's private file into a public post cannot grant it.
create or replace function vuk_priv_private.media_read_391(object_path text,object_owner text)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid(); actor text:=vuk_priv_private.actor_handle();
begin
 if a is null or actor is null or object_path is null or object_path like '%/.emptyFolderPlaceholder' then return false;end if;
 if object_owner=a::text then return true;end if;
 if object_owner is null then
  return exists(select 1 from vuk_priv_private.media_legacy_avatar_391 l join public.vuk_users u on u.handle=l.handle
   where l.path=object_path and vuk_priv_private.media_path_391(u.avatar)=object_path and vuk_priv_private.profile_visible(u.handle));
 end if;
 return exists(select 1 from public.vuk_users u where u.auth_user_id::text=object_owner
   and vuk_priv_private.media_single_391(u.avatar,object_path) and vuk_priv_private.profile_visible(u.handle))
 or exists(select 1 from public.vuk_posts p join public.vuk_users u on lower(u.handle)=lower(p.handle)
   where u.auth_user_id::text=object_owner and vuk_priv_private.media_reference_391(p.image,object_path)
   and (vuk_priv_private.content_visible(p.handle,false) or vuk_priv_private.report_review('post',p.id)))
 or exists(select 1 from public.vuk_stories s join public.vuk_users u on lower(u.handle)=lower(s.handle)
   where u.auth_user_id::text=object_owner and vuk_priv_private.media_single_391(s.media_url,object_path)
   and (s.expires_at>now() or lower(s.handle)=lower(actor))
   and (vuk_priv_private.content_visible(s.handle,true) or vuk_priv_private.report_review('story',s.id)))
 or exists(select 1 from public.vuk_story_highlights h join public.vuk_users u on lower(u.handle)=lower(h.owner_handle)
   where u.auth_user_id::text=object_owner and vuk_priv_private.media_single_391(h.media_url,object_path)
   and (vuk_priv_private.content_visible(h.owner_handle,true) or vuk_priv_private.report_review('story',h.story_id)))
 or exists(select 1 from public.vuk_messages m join public.vuk_users u on lower(u.handle)=lower(m.sender_handle)
   where u.auth_user_id::text=object_owner and m.shared_post->>'mediaType' in ('voice','circle')
   and vuk_priv_private.media_single_391(m.shared_post->>'url',object_path)
   and (lower(m.sender_handle)=lower(actor) or lower(m.receiver_handle)=lower(actor)));
end $$;
revoke all on function vuk_priv_private.media_decode_391(text),vuk_priv_private.media_path_391(text),vuk_priv_private.media_single_391(text,text),vuk_priv_private.media_reference_391(text,text),vuk_priv_private.media_read_391(text,text) from public,anon,authenticated;
grant execute on function vuk_priv_private.media_read_391(text,text) to authenticated;
drop policy if exists "Allow public upload 15m4fw1_1" on storage.objects;
drop policy if exists vuk_media_read_391 on storage.objects;
create policy vuk_media_read_391 on storage.objects for select to authenticated
using(bucket_id='vuk_media' and vuk_priv_private.media_read_391(name,owner_id));
-- Existing authenticated upload policy is retained; new files use immutable keys.
-- Allow removal only by their Storage owner (e.g. failed upload cleanup).
drop policy if exists vuk_media_delete_391 on storage.objects;
create policy vuk_media_delete_391 on storage.objects for delete to authenticated
using(bucket_id='vuk_media' and owner_id=(select auth.uid())::text);

-- Apply only after the 3.9.1 signed-URL client is live and access tests pass.
-- Configuration only: preserve all Storage object names, bytes and DB references.
update storage.buckets set public=false where id='vuk_media' and public=true;
