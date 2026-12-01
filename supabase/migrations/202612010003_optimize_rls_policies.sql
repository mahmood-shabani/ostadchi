-- Optimize existing RLS policies without widening access.
-- Wrap auth.uid() in scalar subqueries so Postgres can evaluate it once per statement.
-- Split ALL policies where they overlap SELECT policies; keep the same row ownership rules.

alter policy "profile owner can read" on public.profiles
  using (id = (select auth.uid()));
alter policy "profile owner can update" on public.profiles
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

alter policy "authenticated users can create projects" on public.projects
  with check (customer_id = (select auth.uid()));
alter policy "project owner can read" on public.projects
  using (customer_id = (select auth.uid()));
alter policy "project owner can update" on public.projects
  using (customer_id = (select auth.uid()))
  with check (customer_id = (select auth.uid()));

alter policy "worker can create proposal" on public.proposals
  with check (worker_id in (
    select wp.id from public.worker_profiles wp
    where wp.user_id = (select auth.uid())
  ));
alter policy "proposal worker or project owner can read" on public.proposals
  using (
    worker_id in (
      select wp.id from public.worker_profiles wp
      where wp.user_id = (select auth.uid())
    )
    or project_id in (
      select p.id from public.projects p
      where p.customer_id = (select auth.uid())
    )
  );

alter policy "customer can create review" on public.reviews
  with check (customer_id = (select auth.uid()));
alter policy "verification owner can read" on public.verifications
  using (worker_id in (
    select wp.id from public.worker_profiles wp
    where wp.user_id = (select auth.uid())
  ));
alter policy "worker owner can insert" on public.worker_profiles
  with check (user_id = (select auth.uid()));
alter policy "worker owner can update" on public.worker_profiles
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- These two policies duplicated the public SELECT policies' exact predicate.
drop policy "categories readable by authenticated users" on public.categories;
drop policy "cities readable by authenticated users" on public.cities;

-- Separate worker-city writes from SELECT so authenticated users can still
-- read the directory's city links without an overlapping ALL policy.
drop policy "workers manage their own city links" on public.worker_cities;
create policy "workers insert own city links" on public.worker_cities
  for insert to authenticated
  with check (exists (
    select 1 from public.worker_profiles wp
    where wp.id = worker_cities.worker_id
      and wp.user_id = (select auth.uid())
  ));
create policy "workers update own city links" on public.worker_cities
  for update to authenticated
  using (exists (
    select 1 from public.worker_profiles wp
    where wp.id = worker_cities.worker_id
      and wp.user_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.worker_profiles wp
    where wp.id = worker_cities.worker_id
      and wp.user_id = (select auth.uid())
  ));
create policy "workers delete own city links" on public.worker_cities
  for delete to authenticated
  using (exists (
    select 1 from public.worker_profiles wp
    where wp.id = worker_cities.worker_id
      and wp.user_id = (select auth.uid())
  ));

-- Admin ALL policies overlapped the separate self-read SELECT policies.
-- Split writes into INSERT/UPDATE/DELETE; owner permission remains required.
drop policy "owners manage admin members" on public.admin_members;
create policy "owners insert admin members" on public.admin_members
  for insert to authenticated
  with check (public.admin_has_permission('admins.manage'));
create policy "owners update admin members" on public.admin_members
  for update to authenticated
  using (public.admin_has_permission('admins.manage'))
  with check (public.admin_has_permission('admins.manage'));
create policy "owners delete admin members" on public.admin_members
  for delete to authenticated
  using (public.admin_has_permission('admins.manage'));

drop policy "owners manage permission overrides" on public.admin_member_permissions;
create policy "owners insert permission overrides" on public.admin_member_permissions
  for insert to authenticated
  with check (public.admin_has_permission('admins.manage'));
create policy "owners update permission overrides" on public.admin_member_permissions
  for update to authenticated
  using (public.admin_has_permission('admins.manage'))
  with check (public.admin_has_permission('admins.manage'));
create policy "owners delete permission overrides" on public.admin_member_permissions
  for delete to authenticated
  using (public.admin_has_permission('admins.manage'));
