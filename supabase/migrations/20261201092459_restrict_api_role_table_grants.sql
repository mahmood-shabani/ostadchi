-- Least-privilege API grants for the Ostadchi public schema.
-- Replaces broad default table grants with CRUD for authenticated users
-- (still constrained by RLS) and read-only public directory/catalog access for anon.

revoke all privileges on all tables in schema public from anon, authenticated;

grant select, insert, update, delete on table
  public.admin_activity_logs, public.admin_member_permissions, public.admin_members,
  public.admin_permissions, public.admin_role_permissions, public.admin_roles,
  public.categories, public.cities, public.profiles, public.projects, public.proposals,
  public.provinces, public.reviews, public.services, public.user_roles,
  public.verifications, public.worker_cities, public.worker_profiles,
  public.worker_public_profiles, public.worker_services
to authenticated;

grant usage, select on all sequences in schema public to authenticated;

grant select on table public.categories, public.cities, public.provinces,
  public.worker_directory, public.worker_public_profiles
to anon;

-- worker_directory is security_invoker=true; grant only columns required by its
-- SELECT, while the existing RLS policies continue to filter the underlying rows.
grant select (id, user_id, profession, bio, category_id, experience_years,
              identity_verified, documents_verified, field_verified,
              is_available, created_at)
on public.worker_profiles to anon;
grant select (worker_id, city_id) on public.worker_cities to anon;
grant select (id, name) on public.cities to anon;
grant select (id, worker_id, rating) on public.reviews to anon;

grant select on public.worker_directory to anon, authenticated;
