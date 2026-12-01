# Supabase database migrations

## Current state: production history is only partially reconstructed

The live Supabase project currently reports these migration versions:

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

The original SQL bodies for the ten historical production migration entries have not been
recovered. Do not invent historical SQL, run `supabase db reset`, replay these
files against production, or treat this repository as a verified fresh-install
bootstrap yet.

## Executable migration directory

The following files are currently kept in `supabase/migrations/`:

- `202612010001_harden_worker_directory_public_profiles.sql`
  - Records the public worker-directory security correction already applied to
    production and verified there.
  - Keeps `profiles` private, projects only public worker identity fields into
    `worker_public_profiles`, uses a locked-down private trigger, and defines
    `worker_directory` with `security_invoker = true`.
  - Do not reapply it to the existing production database; the change is already live.

- `202612010002_reconstructed_admin_rbac.sql`
  - A reconstruction from the live PostgreSQL catalog inspected on 2026-12-01.
  - Recreates the admin RBAC tables, policies, permission function, role/permission
    seeds, and activity-log indexes.
  - This is explicitly **not** the recovered original historical SQL.
  - It is intended for a future clean environment after the core Ostadchi schema
    and Supabase Auth are present.
  - It does not create an owner membership. The owner membership must be added
    using the actual Auth user UUID after the owner account exists.
  - Do not apply it to production: these objects already exist there.

- `20261201091935_optimize_rls_policies.sql`
  - Applied to the current production project as migration
    `20261201091935_optimize_rls_policies`.
  - Wraps `auth.uid()` in scalar subqueries to avoid per-row re-evaluation.
  - Splits overlapping ALL/write policies from SELECT policies and removes
    duplicate authenticated read policies without widening access.
  - After application, Supabase reports no remaining performance warnings.

- `20261201092459_restrict_api_role_table_grants.sql`
  - Applied to production as migration `20261201092459_restrict_api_role_table_grants`.
  - Removes broad default table grants from `anon` and `authenticated`.
  - Re-grants ordinary CRUD to authenticated clients, still constrained by RLS;
    explicitly removes TRUNCATE/REFERENCES/TRIGGER privileges.
  - Grants anonymous clients read-only access to the public directory and only
    the underlying columns required by the `security_invoker` directory view.
  - Smoke tests confirmed anonymous access to `admin_members`, `projects`, and
    `profiles` is denied while `worker_directory` remains readable.

## Archived legacy SQL

The five former files were moved to `supabase/legacy_migrations/` so they cannot
be accidentally replayed as current migrations. Their original contents are
preserved, but their names and/or schemas do not match the live migration history.
In particular, the former `202611140001_initial_schema.sql` describes an older
schema (`service_categories` and legacy profile/worker columns), while the live
database uses `categories`, `display_name`, `is_worker`, and newer structures.
The former worker-directory migration also contained an unsafe
`security_invoker = false` view definition; the later live correction is recorded
in `202612010001_harden_worker_directory_public_profiles.sql`.

## Security notes from the 2026-12-01 live review

- `worker_directory` has no remaining Security Advisor ERROR finding.
- Anonymous access to private profile rows, phone numbers, admin tables, and projects is denied.
- Authenticated API roles do not have TRUNCATE, REFERENCES, or TRIGGER privileges on public tables.
- Anonymous and authenticated reads of the public worker directory were tested.
- `public.admin_has_permission(text)` is executable by authenticated users only;
  this is intentional for the signed-in admin panel and is guarded by
  `auth.uid()`, active membership, and role/override permissions.
- Leaked-password protection remains disabled. The project is intentionally
  staying on the Supabase Free plan; this feature is not available on the current
  plan and will be reconsidered only if the project is upgraded.

## Catalog-derived recovery inventory

See [`recovery/20261201_live_schema_inventory.md`](recovery/20261201_live_schema_inventory.md) for the observed public table columns, key constraints, relationships, views, functions, triggers, RLS status, Storage bucket, and live API-grant posture. This inventory was captured from the live PostgreSQL catalogs; it is not original migration SQL and is not executable.

## Before a fresh production deployment

1. Recover or reconstruct the seven core production migrations from a verified
   schema snapshot, including Storage policies and triggers.
2. Review every reconstructed migration against a disposable database.
3. Run a clean bootstrap and application integration tests.
4. Only then consider using this repository to provision a new Supabase project.

Never run a reset or replay against the existing production project as part of
this reconciliation work.
