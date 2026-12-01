# Ostadchi Admin Panel

Initial Persian RTL admin panel scaffold for Ostadchi.

## Stack
- React + TypeScript + Vite
- Supabase Auth email/password
- Supabase publishable key only in browser
- Admin membership and permission checks via `admin_members` and `admin_has_permission('dashboard.view')`

## Local development
1. Copy `.env.example` to `.env.local`.
2. Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY`.
3. Run `npm install`, then `npm run dev`.

Never put the Supabase service-role/secret key in this frontend. A user must first exist in Supabase Auth and be explicitly added to `public.admin_members` by the owner/bootstrap process.

## Automated build
GitHub Actions builds this panel on pushes to `admin-panel/initial` and uploads `admin-panel/dist/` as the `ostadchi-admin-panel-dist` artifact. The build receives the project's public Supabase URL and publishable key from the workflow. These values are intended for browser use; never add a service-role or secret key.

Current stage: authentication and access gate scaffold. Data-management screens and admin-only data policies are not yet enabled. The workflow builds a static artifact; it does not deploy a public website or configure the custom domain.
The project includes Vite client type declarations for the browser environment variables.

## Current security notes
- The Supabase project remains on the Free plan by decision; leaked-password protection is currently unavailable on this plan and remains a documented warning. Reassess if the project is upgraded.
- The authenticated execution warning for `public.admin_has_permission(text)` is expected: the signed-in panel uses this RPC to check permissions. Anonymous execution is revoked; keep the function's permission checks and restricted grants intact.
- The public worker directory is backed by a separate public-profile projection. Do not grant anonymous access to the private `public.profiles` table or expose phone numbers.
- API table grants were tightened in migration `20261201092459_restrict_api_role_table_grants`: anonymous access to admin tables and projects is denied; signed-in users retain CRUD only where RLS policies permit it; TRUNCATE/REFERENCES/TRIGGER privileges are removed.
- The reconstructed admin RBAC migration documents the current schema state; it is not represented as the original historical SQL migration. Review migration order before any clean database bootstrap.
- RLS performance warnings were cleared on 2026-12-01 by migration `20261201091935_optimize_rls_policies`: `auth.uid()` is evaluated through statement-level scalar subqueries, and overlapping write/read policies were split without widening access. The live Security Advisor now reports no performance warnings.
