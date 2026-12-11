-- Record explicit acceptance of the current legal documents after phone verification.
alter table public.profiles
  add column if not exists terms_version text,
  add column if not exists privacy_version text,
  add column if not exists legal_accepted_at timestamptz;
