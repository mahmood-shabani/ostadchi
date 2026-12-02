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
