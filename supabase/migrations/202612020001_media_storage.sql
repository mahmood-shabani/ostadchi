-- Grant media visibility to the owner role; the frontend never receives a service-role key.
insert into public.admin_permissions(permission_key,name,description)
values ('media.view','مشاهده رسانه‌ها','مشاهده تصاویر پروفایل، نمونه‌کارها و پروژه‌ها')
on conflict (permission_key) do update
set name=excluded.name, description=excluded.description;

insert into public.admin_role_permissions(role_id,permission_key)
select id,'media.view' from public.admin_roles where role_key='owner'
on conflict do nothing;

-- Ostadchi media storage: worker portfolios and project images.
-- Private buckets; each user can manage only their own files.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values
 ('worker-portfolio','worker-portfolio',false,10485760,array['image/jpeg','image/png','image/webp']),
 ('project-images','project-images',false,10485760,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
 public=false,
 file_size_limit=excluded.file_size_limit,
 allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists "worker portfolio owner read" on storage.objects;
create policy "worker portfolio owner read" on storage.objects for select to authenticated
using (bucket_id='worker-portfolio' and (storage.foldername(name))[1]=auth.uid()::text);

drop policy if exists "worker portfolio owner insert" on storage.objects;
create policy "worker portfolio owner insert" on storage.objects for insert to authenticated
with check (
 bucket_id='worker-portfolio'
 and (storage.foldername(name))[1]=auth.uid()::text
 and exists(select 1 from public.worker_profiles wp where wp.user_id=auth.uid())
);

drop policy if exists "worker portfolio owner update" on storage.objects;
create policy "worker portfolio owner update" on storage.objects for update to authenticated
using (bucket_id='worker-portfolio' and (storage.foldername(name))[1]=auth.uid()::text)
with check (bucket_id='worker-portfolio' and (storage.foldername(name))[1]=auth.uid()::text);

drop policy if exists "worker portfolio owner delete" on storage.objects;
create policy "worker portfolio owner delete" on storage.objects for delete to authenticated
using (bucket_id='worker-portfolio' and (storage.foldername(name))[1]=auth.uid()::text);

-- Project files use {project_id}/{customer_uid}/{filename}.
drop policy if exists "project images owner read" on storage.objects;
create policy "project images owner read" on storage.objects for select to authenticated
using (
 bucket_id='project-images'
 and (storage.foldername(name))[2]=auth.uid()::text
 and exists(select 1 from public.projects pr
   where pr.id::text=(storage.foldername(name))[1] and pr.customer_id=auth.uid())
);

drop policy if exists "project images owner insert" on storage.objects;
create policy "project images owner insert" on storage.objects for insert to authenticated
with check (
 bucket_id='project-images'
 and (storage.foldername(name))[2]=auth.uid()::text
 and exists(select 1 from public.projects pr
   where pr.id::text=(storage.foldername(name))[1] and pr.customer_id=auth.uid())
);

drop policy if exists "project images owner update" on storage.objects;
create policy "project images owner update" on storage.objects for update to authenticated
using (
 bucket_id='project-images'
 and (storage.foldername(name))[2]=auth.uid()::text
 and exists(select 1 from public.projects pr
   where pr.id::text=(storage.foldername(name))[1] and pr.customer_id=auth.uid())
)
with check (
 bucket_id='project-images'
 and (storage.foldername(name))[2]=auth.uid()::text
 and exists(select 1 from public.projects pr
   where pr.id::text=(storage.foldername(name))[1] and pr.customer_id=auth.uid())
);

drop policy if exists "project images owner delete" on storage.objects;
create policy "project images owner delete" on storage.objects for delete to authenticated
using (
 bucket_id='project-images'
 and (storage.foldername(name))[2]=auth.uid()::text
 and exists(select 1 from public.projects pr
   where pr.id::text=(storage.foldername(name))[1] and pr.customer_id=auth.uid())
);

-- Admin media review uses short-lived signed URLs and a dedicated permission.
drop policy if exists "admins can view managed media" on storage.objects;
create policy "admins can view managed media" on storage.objects for select to authenticated
using (bucket_id in ('worker-portfolio','project-images') and public.admin_has_permission('media.view'));


-- Admin media listing. Signed URLs are created by the authenticated dashboard client.
create or replace function public.admin_list_media(
  p_bucket text default 'profile-photos',
  p_search text default null,
  p_limit integer default 40,
  p_offset integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_total bigint;
  v_items jsonb;
begin
  if auth.uid() is null or not public.admin_has_permission('media.view') then
    raise exception 'permission denied' using errcode = '42501';
  end if;
  if p_bucket is null or p_bucket not in ('profile-photos','worker-portfolio','project-images') then
    raise exception 'unsupported media bucket' using errcode = '22023';
  end if;

  if p_bucket='profile-photos' then
    select count(*) into v_total from storage.objects o
    left join public.profiles pr on pr.id::text=(storage.foldername(o.name))[1]
    where o.bucket_id=p_bucket and (
      nullif(btrim(p_search),'') is null
      or coalesce(pr.display_name,'') ilike '%'||btrim(p_search)||'%'
      or coalesce(pr.phone,'') ilike '%'||btrim(p_search)||'%'
      or o.name ilike '%'||btrim(p_search)||'%'
    );
    select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_items
    from (
      select o.id,o.name as object_name,o.bucket_id,o.created_at,
        o.metadata->>'mimetype' as mime_type,o.metadata->>'size' as file_size,
        pr.id as owner_id,pr.display_name as owner_name,pr.phone as owner_phone,
        'تصویر پروفایل'::text as media_title
      from storage.objects o
      left join public.profiles pr on pr.id::text=(storage.foldername(o.name))[1]
      where o.bucket_id=p_bucket and (
        nullif(btrim(p_search),'') is null
        or coalesce(pr.display_name,'') ilike '%'||btrim(p_search)||'%'
        or coalesce(pr.phone,'') ilike '%'||btrim(p_search)||'%'
        or o.name ilike '%'||btrim(p_search)||'%'
      )
      order by o.created_at desc
      limit greatest(1,least(coalesce(p_limit,40),100)) offset greatest(coalesce(p_offset,0),0)
    ) x;
  elsif p_bucket='worker-portfolio' then
    select count(*) into v_total from storage.objects o
    left join public.profiles pr on pr.id::text=(storage.foldername(o.name))[1]
    where o.bucket_id=p_bucket and (
      nullif(btrim(p_search),'') is null
      or coalesce(pr.display_name,'') ilike '%'||btrim(p_search)||'%'
      or coalesce(pr.phone,'') ilike '%'||btrim(p_search)||'%'
      or o.name ilike '%'||btrim(p_search)||'%'
    );
    select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_items
    from (
      select o.id,o.name as object_name,o.bucket_id,o.created_at,
        o.metadata->>'mimetype' as mime_type,o.metadata->>'size' as file_size,
        pr.id as owner_id,pr.display_name as owner_name,pr.phone as owner_phone,
        coalesce(wp.profession,'نمونه‌کار استادکار') as media_title
      from storage.objects o
      left join public.profiles pr on pr.id::text=(storage.foldername(o.name))[1]
      left join public.worker_profiles wp on wp.user_id=pr.id
      where o.bucket_id=p_bucket and (
        nullif(btrim(p_search),'') is null
        or coalesce(pr.display_name,'') ilike '%'||btrim(p_search)||'%'
        or coalesce(pr.phone,'') ilike '%'||btrim(p_search)||'%'
        or o.name ilike '%'||btrim(p_search)||'%'
      )
      order by o.created_at desc
      limit greatest(1,least(coalesce(p_limit,40),100)) offset greatest(coalesce(p_offset,0),0)
    ) x;
  else
    select count(*) into v_total from storage.objects o
    left join public.projects pj on pj.id::text=(storage.foldername(o.name))[1]
    left join public.profiles pr on pr.id=pj.customer_id
    where o.bucket_id=p_bucket and (
      nullif(btrim(p_search),'') is null
      or coalesce(pr.display_name,'') ilike '%'||btrim(p_search)||'%'
      or coalesce(pr.phone,'') ilike '%'||btrim(p_search)||'%'
      or coalesce(pj.title,'') ilike '%'||btrim(p_search)||'%'
      or o.name ilike '%'||btrim(p_search)||'%'
    );
    select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_items
    from (
      select o.id,o.name as object_name,o.bucket_id,o.created_at,
        o.metadata->>'mimetype' as mime_type,o.metadata->>'size' as file_size,
        pr.id as owner_id,pr.display_name as owner_name,pr.phone as owner_phone,
        coalesce(pj.title,'تصویر پروژه') as media_title
      from storage.objects o
      left join public.projects pj on pj.id::text=(storage.foldername(o.name))[1]
      left join public.profiles pr on pr.id=pj.customer_id
      where o.bucket_id=p_bucket and (
        nullif(btrim(p_search),'') is null
        or coalesce(pr.display_name,'') ilike '%'||btrim(p_search)||'%'
        or coalesce(pr.phone,'') ilike '%'||btrim(p_search)||'%'
        or coalesce(pj.title,'') ilike '%'||btrim(p_search)||'%'
        or o.name ilike '%'||btrim(p_search)||'%'
      )
      order by o.created_at desc
      limit greatest(1,least(coalesce(p_limit,40),100)) offset greatest(coalesce(p_offset,0),0)
    ) x;
  end if;
  return jsonb_build_object(
    'total',v_total,'items',v_items,
    'limit',greatest(1,least(coalesce(p_limit,40),100)),
    'offset',greatest(coalesce(p_offset,0),0)
  );
end;
$$;

revoke all on function public.admin_list_media(text,text,integer,integer) from public, anon;
grant execute on function public.admin_list_media(text,text,integer,integer) to authenticated;
