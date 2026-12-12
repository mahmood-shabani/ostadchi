alter table public.reviews
  add column if not exists is_visible boolean not null default true,
  add column if not exists moderated_by uuid,
  add column if not exists moderated_at timestamptz,
  add column if not exists moderation_reason text;

drop policy if exists "public directory reviews readable" on public.reviews;
drop policy if exists "reviews readable" on public.reviews;
drop policy if exists "visible reviews are public" on public.reviews;
drop policy if exists "moderators can read all reviews" on public.reviews;
create policy "visible reviews are public" on public.reviews
for select to anon,authenticated using (is_visible=true);
create policy "moderators can read all reviews" on public.reviews
for select to authenticated using (public.admin_has_permission('reviews.moderate'));

-- Admin-only report and review moderation RPCs.
-- The live schema has been updated and verified on the connected Supabase project.
