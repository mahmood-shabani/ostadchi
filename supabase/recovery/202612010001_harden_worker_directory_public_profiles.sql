-- Ostadchi: harden the public worker directory without exposing private profiles.
-- This migration records the security correction already applied to the live project.
-- It is intentionally not applied to the production database from this commit.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table if not exists public.worker_public_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  display_name text,
  avatar_url text,
  updated_at timestamptz not null default now()
);

alter table public.worker_public_profiles enable row level security;

drop policy if exists "public worker directory profile read"
  on public.worker_public_profiles;
create policy "public worker directory profile read"
  on public.worker_public_profiles
  for select to anon, authenticated
  using (true);

revoke all on table public.worker_public_profiles from anon, authenticated;
grant select on table public.worker_public_profiles to anon, authenticated;

-- The private profiles table must never be readable by anonymous clients.
revoke all privileges on table public.profiles from anon;

create or replace function private.sync_worker_public_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if tg_op = 'DELETE' then
    delete from public.worker_public_profiles where user_id = old.id;
    return old;
  end if;

  if new.is_worker is true then
    insert into public.worker_public_profiles
      (user_id, display_name, avatar_url, updated_at)
    values
      (new.id, new.display_name, new.avatar_url, now())
    on conflict (user_id) do update
      set display_name = excluded.display_name,
          avatar_url = excluded.avatar_url,
          updated_at = now();
  else
    delete from public.worker_public_profiles where user_id = new.id;
  end if;

  return new;
end;
$function$;

revoke all on function private.sync_worker_public_profile()
  from public, anon, authenticated;

drop trigger if exists sync_worker_public_profile_trigger
  on public.profiles;

create trigger sync_worker_public_profile_trigger
  after insert or update of is_worker, display_name, avatar_url or delete
  on public.profiles
  for each row
  execute function private.sync_worker_public_profile();

-- Backfill public directory identity fields for existing workers.
insert into public.worker_public_profiles
  (user_id, display_name, avatar_url, updated_at)
select id, display_name, avatar_url, now()
from public.profiles
where is_worker is true
on conflict (user_id) do update
  set display_name = excluded.display_name,
      avatar_url = excluded.avatar_url,
      updated_at = now();

delete from public.worker_public_profiles p
where not exists (
  select 1
  from public.profiles u
  where u.id = p.user_id
    and u.is_worker is true
);

-- Replace the legacy SECURITY DEFINER-style view with an invoker view
-- that joins only the explicitly public profile projection.
create or replace view public.worker_directory
with (security_invoker = true)
as
select
  wp.user_id,
  p.display_name,
  wp.profession as headline,
  wp.bio,
  c.name as city,
  wp.category_id,
  wp.experience_years as years_experience,
  (wp.identity_verified or wp.documents_verified or wp.field_verified) as is_verified,
  wp.is_available,
  p.avatar_url,
  wp.created_at,
  coalesce(round(avg(r.rating), 1), 0::numeric) as rating,
  count(r.id)::integer as review_count
from public.worker_profiles wp
join public.worker_public_profiles p on p.user_id = wp.user_id
join public.worker_cities wc on wc.worker_id = wp.id
join public.cities c on c.id = wc.city_id
left join public.reviews r on r.worker_id = wp.id
group by
  wp.id, wp.user_id, p.display_name, p.avatar_url, wp.profession, wp.bio,
  c.name, wp.category_id, wp.experience_years, wp.identity_verified,
  wp.documents_verified, wp.field_verified, wp.is_available, wp.created_at;

grant select on public.worker_directory to anon, authenticated;
