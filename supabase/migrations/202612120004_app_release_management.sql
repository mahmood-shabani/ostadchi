insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('app-releases','app-releases',true,104857600,array['application/vnd.android.package-archive','application/octet-stream'])
on conflict(id) do update set public=true,file_size_limit=104857600,allowed_mime_types=excluded.allowed_mime_types;

create table if not exists public.app_releases(
 id uuid primary key default gen_random_uuid(),
 version text not null,
 build_number integer not null check(build_number>0),
 release_notes text not null default '',
 object_path text not null unique,
 file_size bigint not null check(file_size>0),
 is_current boolean not null default false,
 published_by uuid references auth.users(id) on delete set null,
 published_at timestamptz not null default now(),
 created_at timestamptz not null default now(),
 unique(version,build_number)
);
create unique index if not exists app_releases_one_current_idx on public.app_releases(is_current) where is_current=true;
alter table public.app_releases enable row level security;
grant select on public.app_releases to anon,authenticated;
drop policy if exists "public can view current app release" on public.app_releases;
create policy "public can view current app release" on public.app_releases for select to anon,authenticated using(is_current=true);
drop policy if exists "admins can view all app releases" on public.app_releases;
create policy "admins can view all app releases" on public.app_releases for select to authenticated using(public.admin_has_permission('app.release.manage'));

drop policy if exists "public can download app releases" on storage.objects;
create policy "public can download app releases" on storage.objects for select to anon,authenticated using(bucket_id='app-releases');
drop policy if exists "admins can upload app releases" on storage.objects;
create policy "admins can upload app releases" on storage.objects for insert to authenticated with check(bucket_id='app-releases' and public.admin_has_permission('app.release.manage'));
drop policy if exists "admins can update app releases" on storage.objects;
create policy "admins can update app releases" on storage.objects for update to authenticated using(bucket_id='app-releases' and public.admin_has_permission('app.release.manage')) with check(bucket_id='app-releases' and public.admin_has_permission('app.release.manage'));
drop policy if exists "admins can delete app releases" on storage.objects;
create policy "admins can delete app releases" on storage.objects for delete to authenticated using(bucket_id='app-releases' and public.admin_has_permission('app.release.manage'));

create or replace function public.admin_publish_app_release(p_version text,p_build_number integer,p_release_notes text,p_object_path text,p_file_size bigint)
returns uuid language plpgsql security definer set search_path=''
as $$
declare v_id uuid;
begin
 if auth.uid() is null or not public.admin_has_permission('app.release.manage') then raise exception 'permission denied' using errcode='42501'; end if;
 if p_version !~ '^[0-9]+[.][0-9]+[.][0-9]+$' or p_build_number<=0 then raise exception 'invalid version or build number'; end if;
 if p_object_path !~ ('^releases/'||auth.uid()::text||'/[A-Za-z0-9._+-]+[.]apk$') then raise exception 'invalid release object path'; end if;
 if p_file_size<=0 or p_file_size>104857600 then raise exception 'invalid file size'; end if;
 update public.app_releases set is_current=false where is_current=true;
 insert into public.app_releases(version,build_number,release_notes,object_path,file_size,is_current,published_by)
 values(p_version,p_build_number,left(coalesce(p_release_notes,''),5000),p_object_path,p_file_size,true,auth.uid())
 returning id into v_id;
 insert into public.admin_activity_logs(actor_user_id,action,target_type,target_id,details)
 values(auth.uid(),'app_release_published','app_release',v_id::text,jsonb_build_object('version',p_version,'build_number',p_build_number,'file_size',p_file_size));
 return v_id;
end;
$$;
revoke all on function public.admin_publish_app_release(text,integer,text,text,bigint) from public,anon;
grant execute on function public.admin_publish_app_release(text,integer,text,text,bigint) to authenticated;
