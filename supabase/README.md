# Supabase database migrations

## Important: migration history reconciliation is incomplete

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

The repository migration directory contains older/differently named files. In particular,
`202611140001_initial_schema.sql` describes a legacy schema (`service_categories`,
legacy `profiles` fields, and a legacy `worker_profiles` layout) that does not match
the live database schema (`categories`, `display_name`, `is_worker`, etc.).

Do **not** run `supabase db reset`, replay the repository migration directory against
the live project, or treat the current directory as a verified clean-install history.
The historical SQL for all ten live migration entries has not yet been recovered, so
those entries must not be recreated from guessed SQL.

## Reconciled live security correction

`202612010001_harden_worker_directory_public_profiles.sql` records the later live
security correction for the public worker directory:

- private `profiles` remains private to its owner;
- public directory identity fields are projected into `worker_public_profiles`;
- the projection is maintained by a private, locked-down trigger function;
- `worker_directory` uses `security_invoker = true`;
- anonymous clients can read the directory but not private profile fields such as phone.

This migration is a repository record of changes already applied and verified on the
live project. It has **not** been applied again to production from this repository commit.

## Remaining reconciliation work

Before this repository can be used to provision a fresh Supabase project, recover and
review the exact SQL for the ten live migration entries, align their filenames/versions
with Supabase migration history, and test a clean database bootstrap separately.
The admin RBAC migrations also need their original SQL restored; current live state was
inspected, but historical SQL should not be fabricated from catalog snapshots.
