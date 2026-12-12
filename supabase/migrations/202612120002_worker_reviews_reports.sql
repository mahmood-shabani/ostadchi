-- Ratings are accepted only for a completed project assigned to the reviewed worker.
create or replace function public.validate_worker_review()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  v_worker_user_id uuid;
  v_customer_id uuid;
  v_status text;
  v_target_worker_id uuid;
begin
  select wp.user_id into v_worker_user_id
  from public.worker_profiles wp
  where wp.id = new.worker_id;

  select p.customer_id, p.status, p.target_worker_id
    into v_customer_id, v_status, v_target_worker_id
  from public.projects p
  where p.id = new.project_id;

  if v_customer_id is null or v_customer_id <> new.customer_id then
    raise exception 'این درخواست متعلق به حساب شما نیست.';
  end if;
  if v_status <> 'completed' then
    raise exception 'ثبت امتیاز فقط پس از تکمیل درخواست ممکن است.';
  end if;
  if v_target_worker_id is distinct from v_worker_user_id then
    raise exception 'این درخواست برای این استادکار ثبت نشده است.';
  end if;
  return new;
end;
$$;

drop trigger if exists validate_worker_review_before_write on public.reviews;
create trigger validate_worker_review_before_write
before insert or update on public.reviews
for each row execute function public.validate_worker_review();

create table if not exists public.worker_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  worker_id uuid not null references public.worker_profiles(id) on delete cascade,
  reason text not null check (reason in (
    'fraud', 'harassment', 'false_information', 'poor_quality',
    'inappropriate_behavior', 'other'
  )),
  details text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'reviewing', 'resolved', 'dismissed')),
  admin_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (char_length(details) <= 2000)
);

create index if not exists idx_worker_reports_status_created
  on public.worker_reports(status, created_at desc);
create index if not exists idx_worker_reports_worker_created
  on public.worker_reports(worker_id, created_at desc);

alter table public.worker_reports enable row level security;
grant insert, select on public.worker_reports to authenticated;

drop policy if exists "users can submit worker reports" on public.worker_reports;
create policy "users can submit worker reports"
on public.worker_reports for insert to authenticated
with check (
  reporter_id = (select auth.uid())
  and exists (
    select 1 from public.worker_profiles wp
    where wp.id = worker_id and wp.user_id <> (select auth.uid())
  )
);

drop policy if exists "admins can view worker reports" on public.worker_reports;
create policy "admins can view worker reports"
on public.worker_reports for select to authenticated
using (
  exists (
    select 1
    from public.admin_members am
    join public.admin_roles ar on ar.id = am.role_id
    where am.user_id = (select auth.uid())
      and am.is_active = true
      and ar.role_key in ('owner', 'super_admin', 'content_moderator')
  )
);

grant select on public.worker_reports to authenticated;
