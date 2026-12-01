-- =====================================================================
-- Hidden Cairo – Member 1: Authentication & User Profile
--
-- Creates:
--   * public.profiles (1:1 with auth.users) + RLS (own row only)
--   * trigger that creates a profile on sign-up
--   * column-level privileges (clients can't change id/created_at)
--   * RPCs: is_username_available, get_public_profiles, delete_own_account
--   * private "avatars" storage bucket + per-user folder policies
--
-- Idempotent: safe to re-run. Apply with `supabase db push` or paste into
-- the SQL editor of a NON-production project first.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Table
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  full_name     text,
  username      text,
  avatar_path   text,
  reduce_motion boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  -- Same rules as lib/core/utils/validators.dart, enforced server-side so a
  -- modified client can't bypass them.
  constraint profiles_full_name_valid check (
    full_name is null or (
      char_length(full_name) between 2 and 60
      and full_name = btrim(full_name)
      and full_name !~ '[[:cntrl:]]'
    )
  ),
  constraint profiles_username_valid check (
    username is null or username ~ '^[a-z][a-z0-9_]{2,19}$'
  ),
  -- A profile may only point at a file inside its OWN storage folder
  -- (prevents referencing another user's photo).
  constraint profiles_avatar_path_own_folder check (
    avatar_path is null or (
      avatar_path ~ ('^' || id::text || '/[0-9]{10,16}\.(jpg|png|webp)$')
    )
  )
);

comment on table public.profiles is
  'Member 1: one row per auth user. Email lives in auth.users only.';

create unique index if not exists profiles_username_key
  on public.profiles (username) where username is not null;

-- ---------------------------------------------------------------------
-- 2. updated_at maintenance
-- ---------------------------------------------------------------------
create or replace function public.hc_member1_set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.hc_member1_set_updated_at();

-- ---------------------------------------------------------------------
-- 3. Create a profile for every new auth user
--    full_name comes from signUp(data: {'full_name': ...}); it is
--    sanitised here so a bad value can never make sign-up fail.
-- ---------------------------------------------------------------------
create or replace function public.hc_member1_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := btrim(regexp_replace(
    coalesce(new.raw_user_meta_data ->> 'full_name', ''), '\s+', ' ', 'g'));
begin
  if char_length(v_name) < 2 or char_length(v_name) > 60 or v_name ~ '[[:cntrl:]]' then
    v_name := null;
  end if;

  insert into public.profiles (id, full_name)
  values (new.id, v_name)
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.hc_member1_handle_new_user();

-- Backfill users that existed before this migration.
insert into public.profiles (id)
select u.id from auth.users u
on conflict (id) do nothing;

-- ---------------------------------------------------------------------
-- 4. Privileges + Row Level Security
-- ---------------------------------------------------------------------
alter table public.profiles enable row level security;

revoke all on public.profiles from anon;
revoke all on public.profiles from authenticated;
grant select on public.profiles to authenticated;
-- Only these columns are client-writable; id/created_at/updated_at are not.
grant update (full_name, username, avatar_path, reduce_motion)
  on public.profiles to authenticated;
-- No INSERT (trigger creates rows) and no DELETE (cascades from auth.users).

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- ---------------------------------------------------------------------
-- 5. RPC: username availability (profiles are private, so the client
--    can't query other rows directly)
-- ---------------------------------------------------------------------
create or replace function public.is_username_available(p_username text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if p_username is null or p_username !~ '^[a-z][a-z0-9_]{2,19}$' then
    return false;
  end if;
  return not exists (
    select 1 from public.profiles p
    where p.username = p_username and p.id <> (select auth.uid())
  );
end;
$$;

-- ---------------------------------------------------------------------
-- 6. RPC for other members (leaderboard, social): minimal public identity
--    of OTHER users. Exposes only a display name and avatar path – never
--    email, full name or preferences.
--    Usage: supabase.rpc('get_public_profiles', params: {'p_ids': [...]})
-- ---------------------------------------------------------------------
create or replace function public.get_public_profiles(p_ids uuid[])
returns table (id uuid, display_name text, avatar_path text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id,
         -- @username when set, otherwise a neutral label; never any part
         -- of full_name.
         coalesce('@' || p.username, 'Explorer') as display_name,
         p.avatar_path
  from public.profiles p
  where (select auth.uid()) is not null
    and p.id = any (p_ids[1:200]);  -- cap batch size
$$;

-- ---------------------------------------------------------------------
-- 7. RPC: delete own account
--    Deletes the caller's auth.users row; profiles (and any other table
--    with `references auth.users on delete cascade`) are removed with it.
--    The client re-verifies the password and removes storage files first
--    (storage objects can't be deleted via SQL).
-- ---------------------------------------------------------------------
create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  delete from auth.users where id = v_uid;
end;
$$;

-- Functions are executable by PUBLIC by default: lock them down.
revoke all on function public.is_username_available(text) from public, anon;
revoke all on function public.get_public_profiles(uuid[]) from public, anon;
revoke all on function public.delete_own_account() from public, anon;
revoke all on function public.hc_member1_handle_new_user() from public, anon, authenticated;
grant execute on function public.is_username_available(text) to authenticated;
grant execute on function public.get_public_profiles(uuid[]) to authenticated;
grant execute on function public.delete_own_account() to authenticated;

-- ---------------------------------------------------------------------
-- 8. Storage: private "avatars" bucket
--    Server-side limits (2 MB, image types) back up client validation.
--
--    PRE-MIGRATION TEAM CHECK: if a bucket with id 'avatars' already exists,
--    the upsert below forces it private with a 2 MB / image-only limit, and
--    the policies below replace any policies with the same names
--    (avatars_select, avatars_insert_own, avatars_delete_own). Confirm with
--    the team that no other feature uses an 'avatars' bucket or those
--    policy names before applying.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Is this object some user's CURRENT avatar? (security definer so it can
-- read profiles past RLS; returns only a boolean)
create or replace function public.is_current_avatar(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.profiles p where p.avatar_path = p_name);
$$;
revoke all on function public.is_current_avatar(text) from public, anon;
grant execute on function public.is_current_avatar(text) to authenticated;

-- READ: your own files, plus other users' *current* avatars (needed for
-- leaderboards/social). Old or orphaned files of other users stay hidden.
drop policy if exists avatars_select on storage.objects;
create policy avatars_select
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'avatars'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_current_avatar(name)
    )
  );

-- UPLOAD: only into <your-uid>/<digits>.<jpg|png|webp>
drop policy if exists avatars_insert_own on storage.objects;
create policy avatars_insert_own
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and name ~ '^[0-9a-f-]{36}/[0-9]{10,16}\.(jpg|png|webp)$'
  );

-- No UPDATE policy on purpose: files are never overwritten (no upsert), so
-- nobody – including the owner – can replace an existing object in place.

-- DELETE: only your own files.
drop policy if exists avatars_delete_own on storage.objects;
create policy avatars_delete_own
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
