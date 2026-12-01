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

Only migrations whose versions are already present in the live Supabase migration
ledger are kept in `supabase/migrations/`:

- `20261201091935_optimize_rls_policies.sql`
- `20261201092459_restrict_api_role_table_grants.sql`

Both have been applied to production and verified. Do not edit their timestamps
or reapply them to the existing project.

## Catalog-derived recovery SQL (not executable migrations)

The following SQL files are retained under `supabase/recovery/` and intentionally
excluded from the migration runner:

- `202612010001_harden_worker_directory_public_profiles.sql`
  - Records a public worker-directory security correction that was applied
    directly to production and verified, but is not in the migration ledger.
- `202612010002_reconstructed_admin_rbac.sql`
  - Reconstructs RBAC objects from the live catalog; it is not the recovered
    original historical migration.
  - Intended only as reference material for a future clean environment after
    the core schema and Supabase Auth exist.
  - Does not seed the owner membership.

These files are excluded from `supabase/migrations/` because their versions are
not in the live ledger. Keeping them out prevents accidental replay or migration
ordering conflicts.

## Archived legacy SQL

The five former files were moved to `supabase/legacy_migrations/` so they cannot
be accidentally replayed as current migrations. Their original contents are
preserved, but their names and/or schemas do not match the live migration history.
In particular, the former `202611140001_initial_schema.sql` describes an older
schema (`service_categories` and legacy profile/worker columns), while the live
database uses `categories`, `display_name`, `is_worker`, and newer structures.
The former worker-directory migration also contained an unsafe
`security_invoker = false` view definition; the live correction is documented in
`recovery/202612010001_harden_worker_directory_public_profiles.sql`.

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
