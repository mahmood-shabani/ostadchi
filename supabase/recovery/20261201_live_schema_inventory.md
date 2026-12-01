# Live Supabase schema inventory — 2026-12-01

> This is a catalog-derived reconstruction of the live database, not the original
> SQL text of the historical migrations. It is documentation for recovery and
> clean-room planning. It is not an executable migration and must not be replayed
> against the current production project.

Project: `lvadrcplahdvfwrunkce` (eu-central-1, Free plan).

## Migration ledger observed in production

| Version | Name |
|---|---|
| 20261025224527 | ostadchi_initial_schema |
| 20261115084742 | add_user_roles_and_sync_worker_flag |
| 20261115084803 | harden_user_role_triggers |
| 20261123080710 | allow_users_insert_own_profile |
| 20261123141608 | add_profile_photo_storage |
| 20261123141741 | add_worker_city_directory |
| 20261124225730 | expanded_service_categories |
| 20261130065830 | create_admin_access_control |
| 20261130070033 | restrict_admin_management_to_owner |
| 20261130224321 | restrict_admin_permission_rpc_to_authenticated |
| 20261201091935 | optimize_rls_policies |
| 20261201092459 | restrict_api_role_table_grants |

Supabase's migration ledger exposes version and name, not the historical SQL bodies.
The first ten bodies therefore cannot be claimed as recovered originals.

## Public base tables and columns

| Table | Columns (in order) |
|---|---|
| `profiles` | id uuid, phone text, display_name text, selected_city_id uuid, avatar_url text, is_worker boolean, created_at timestamptz, updated_at timestamptz |
| `user_roles` | user_id uuid, role text, created_at timestamptz |
| `categories` | id uuid, name text, icon_key text, is_active boolean, created_at timestamptz, parent_id uuid |
| `services` | id uuid, category_id uuid, name text, is_active boolean, created_at timestamptz |
| `provinces` | id uuid, code integer, name text, is_active boolean, created_at timestamptz |
| `cities` | id uuid, name text, province text, is_active boolean, created_at timestamptz, province_id uuid |
| `worker_profiles` | id uuid, user_id uuid, profession text, bio text, experience_years integer, base_price numeric(14,2), identity_verified boolean, documents_verified boolean, field_verified boolean, field_verified_at timestamptz, created_at timestamptz, updated_at timestamptz, category_id uuid, is_available boolean |
| `worker_cities` | worker_id uuid, city_id uuid |
| `worker_services` | worker_id uuid, service_id uuid |
| `projects` | id uuid, customer_id uuid, city_id uuid, title text, description text, budget_min numeric(14,2), budget_max numeric(14,2), status text, created_at timestamptz, updated_at timestamptz, category_id uuid, target_worker_id uuid |
| `proposals` | id uuid, project_id uuid, worker_id uuid, price numeric(14,2), estimated_days integer, message text, status text, created_at timestamptz |
| `reviews` | id uuid, project_id uuid, worker_id uuid, customer_id uuid, rating smallint, comment text, created_at timestamptz |
| `verifications` | id uuid, worker_id uuid, verification_type text, status text, verified_at timestamptz, notes text, created_at timestamptz |
| `worker_public_profiles` | user_id uuid, display_name text, avatar_url text, updated_at timestamptz |
| `admin_roles` | id uuid, role_key text, name text, description text, is_system boolean, created_at timestamptz |
| `admin_permissions` | permission_key text, name text, description text |
| `admin_role_permissions` | role_id uuid, permission_key text |
| `admin_members` | user_id uuid, role_id uuid, is_active boolean, invited_by uuid, created_at timestamptz, updated_at timestamptz |
| `admin_member_permissions` | user_id uuid, permission_key text, allowed boolean, updated_by uuid, updated_at timestamptz |
| `admin_activity_logs` | id bigint identity, actor_user_id uuid, action text, target_type text, target_id text, details jsonb, created_at timestamptz |

## Key constraints and relationships

- `profiles.id -> auth.users.id ON DELETE CASCADE`; `profiles.selected_city_id -> cities.id ON DELETE SET NULL`.
- `user_roles.user_id -> profiles.id ON DELETE CASCADE`; role CHECK permits only `customer` and `worker`. The self-insert policy cannot create an admin role.
- `user_roles` primary key is `(user_id, role)`; its insert policy permits a user to select the worker role for their own account. Worker flag synchronization is trigger-driven.
- `categories.parent_id -> categories.id ON DELETE SET NULL`; category name is unique.
- `cities.province_id -> provinces.id`; city name is unique within a province.
- `worker_profiles.user_id -> profiles.id ON DELETE CASCADE`, unique; category references categories; experience years must be nonnegative.
- `worker_cities` primary key `(worker_id, city_id)`; references worker_profiles and cities.
- `worker_services` primary key `(worker_id, service_id)`; references worker_profiles and services.
- `projects.customer_id -> profiles.id ON DELETE CASCADE`; city references cities; optional category and target worker references. Status is constrained to draft/open/assigned/in_progress/completed/cancelled.
- `proposals.project_id -> projects.id ON DELETE CASCADE`; `worker_id -> worker_profiles.id ON DELETE CASCADE`; unique per project/worker. Estimated days must be positive when present; status is pending/accepted/rejected/withdrawn.
- `reviews` references project, worker profile, and customer profile; rating is 1–5; one review per project.
- `verifications.worker_id -> worker_profiles.id ON DELETE CASCADE`; type is identity/documents/field; status is pending/approved/rejected.
- `worker_public_profiles.user_id -> profiles.id ON DELETE CASCADE`.
- Admin memberships reference auth.users and admin_roles; permission mappings reference admin_permissions.

## Views, functions, and triggers

- View: `public.worker_directory`, configured with `security_invoker = true`. It joins worker_profiles, worker_public_profiles, worker_cities, cities, and reviews; it returns public worker identity/profile fields, availability, verification aggregate, rating, and review count.
- Function: `public.admin_has_permission(text)`, SQL STABLE SECURITY DEFINER with empty search_path. It checks the current `auth.uid()`, active admin membership, owner role, role grants, and per-user permission overrides. EXECUTE is revoked from PUBLIC/anon and granted to authenticated for the admin panel.
- Function: `private.sync_worker_public_profile()`, SECURITY DEFINER with empty search_path; trigger maintains the public projection from profiles. The private schema is not exposed to API roles and function EXECUTE is revoked from API roles.
- Function: `public.sync_profile_worker_flag()`, SECURITY DEFINER; maintains `profiles.is_worker` from the worker role in user_roles.
- Function: `public.set_updated_at()`; maintains updated_at on profiles, projects, and worker_profiles.
- Triggers observed: profiles_updated_at; sync_worker_public_profile_trigger; projects_updated_at; user_roles_sync_worker_flag; worker_profiles_updated_at.

## Storage

- Bucket: `profile-photos`, public read enabled, 5 MiB limit, MIME allowlist image/jpeg, image/png, image/webp.
- Policies: public SELECT for profile-photos; authenticated INSERT/UPDATE/DELETE limited to paths whose first folder is the authenticated user's UUID.

## RLS and API grants

- RLS is enabled on all 20 public base tables.
- Private `profiles` has no anonymous table grant; phone numbers remain private.
- Anonymous access to admin tables and projects is denied.
- Anonymous access to `worker_directory` remains read-only. Because the view is security-invoker, anon has only the required underlying column SELECT grants on worker_profiles, worker_cities, cities, and reviews.
- Authenticated API users have ordinary CRUD grants on base tables, with row access controlled by RLS. TRUNCATE, REFERENCES, and TRIGGER are not granted.
- The current live role-grant hardening was smoke-tested: anon cannot SELECT admin_members/projects/profiles; anon can read worker_directory; authenticated cannot TRUNCATE admin_members; owner permission checks pass under an authenticated JWT-sub simulation.

## Reconstructed SQL versus original history

- `supabase/migrations/202612010002_reconstructed_admin_rbac.sql` is a catalog-derived reconstruction, not original historical SQL.
- `supabase/migrations/202612010001_harden_worker_directory_public_profiles.sql`,
  `20261201091935_optimize_rls_policies.sql`, and
  `20261201092459_restrict_api_role_table_grants.sql` record live corrections already applied.
- The archived legacy migrations are preserved under `supabase/legacy_migrations/`.
- Do not use the archived files as a fresh bootstrap. Before a clean bootstrap, convert this inventory into ordered, reviewed migrations and test them on a disposable Supabase project, including seed data, Auth triggers, Storage policies, and all RLS rules.
