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

Current stage: authentication and access gate scaffold. Data-management screens and admin-only data policies are not yet enabled.