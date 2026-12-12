-- =====================================================================
-- Hidden Cairo – Member 4: Historical Content & Collection
--
-- Creates:
--   * public.user_discoveries  (one row per user + landmark; written when a
--                               Member 3 quest at the landmark is completed,
--                               or when Member 5's check-in discovers it)
--   * public.saved_locations   (landmarks the explorer saved for later)
--   * public.photo_memories    (the explorer's own photos at landmarks)
--   * private "photo-memories" storage bucket + per-user folder policies
--
-- Landmark content (stories, facts, images) is static in the app
-- (lib/core/constants/cairo_locations.dart + cairo_history.dart), keyed by
-- Member 2's stable ids, so no catalog table is needed. XP is NOT written
-- here: Member 5's award_xp RPC stays the only XP writer.
--
-- Requires the Member 1 migration (auth.users). Idempotent: safe to re-run.
-- Apply to a NON-production project first.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Tables
-- ---------------------------------------------------------------------
create table if not exists public.user_discoveries (
  user_id       uuid not null default auth.uid()
                  references auth.users (id) on delete cascade,
  location_id   text not null check (location_id ~ '^[a-z0-9_]{3,64}$'),
  quest_id      text check (quest_id is null or quest_id ~ '^[a-z0-9_]{3,64}$'),
  source        text not null default 'quest'
                  check (source in ('quest', 'check_in')),
  discovered_at timestamptz not null default now(),
  primary key (user_id, location_id)
);

create table if not exists public.saved_locations (
  user_id     uuid not null default auth.uid()
                references auth.users (id) on delete cascade,
  location_id text not null check (location_id ~ '^[a-z0-9_]{3,64}$'),
  saved_at    timestamptz not null default now(),
  primary key (user_id, location_id)
);

create table if not exists public.photo_memories (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null default auth.uid()
                 references auth.users (id) on delete cascade,
  location_id  text not null check (location_id ~ '^[a-z0-9_]{3,64}$'),
  storage_path text not null check (length(storage_path) between 10 and 200),
  caption      text check (caption is null or char_length(caption) <= 200),
  created_at   timestamptz not null default now()
);

create index if not exists photo_memories_user_idx
  on public.photo_memories (user_id, created_at desc);

-- ---------------------------------------------------------------------
-- 2. Guard trigger: a discovery keeps its original date and quest
-- ---------------------------------------------------------------------
create or replace function public.hc_member4_guard_discovery()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    new.user_id := old.user_id;
    new.location_id := old.location_id;
    new.discovered_at := old.discovered_at;
    new.quest_id := coalesce(old.quest_id, new.quest_id);
    new.source := old.source;
  end if;
  return new;
end;
$$;

drop trigger if exists user_discoveries_guard on public.user_discoveries;
create trigger user_discoveries_guard
  before update on public.user_discoveries
  for each row execute function public.hc_member4_guard_discovery();

revoke all on function public.hc_member4_guard_discovery()
  from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- 3. Privileges + Row Level Security
-- ---------------------------------------------------------------------
alter table public.user_discoveries enable row level security;
alter table public.saved_locations enable row level security;
alter table public.photo_memories enable row level security;

revoke all on public.user_discoveries from anon, authenticated;
revoke all on public.saved_locations from anon, authenticated;
revoke all on public.photo_memories from anon, authenticated;

-- Discoveries: read own, add own. No update/delete from the client, so the
-- date and quest of a discovery can't be rewritten.
grant select on public.user_discoveries to authenticated;
grant insert (user_id, location_id, quest_id, source, discovered_at)
  on public.user_discoveries to authenticated;

drop policy if exists user_discoveries_select_own on public.user_discoveries;
create policy user_discoveries_select_own
  on public.user_discoveries for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists user_discoveries_insert_own on public.user_discoveries;
create policy user_discoveries_insert_own
  on public.user_discoveries for insert
  to authenticated
  with check (user_id = (select auth.uid()));

-- Saved locations: read, add and remove own.
grant select, delete on public.saved_locations to authenticated;
grant insert (user_id, location_id, saved_at)
  on public.saved_locations to authenticated;

drop policy if exists saved_locations_select_own on public.saved_locations;
create policy saved_locations_select_own
  on public.saved_locations for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists saved_locations_insert_own on public.saved_locations;
create policy saved_locations_insert_own
  on public.saved_locations for insert
  to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists saved_locations_delete_own on public.saved_locations;
create policy saved_locations_delete_own
  on public.saved_locations for delete
  to authenticated
  using (user_id = (select auth.uid()));

-- Photo memories: read, add and delete own. Photos are private: no policy
-- ever lets another user read or delete a row.
grant select, delete on public.photo_memories to authenticated;
grant insert (id, user_id, location_id, storage_path, caption)
  on public.photo_memories to authenticated;

drop policy if exists photo_memories_select_own on public.photo_memories;
create policy photo_memories_select_own
  on public.photo_memories for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists photo_memories_insert_own on public.photo_memories;
create policy photo_memories_insert_own
  on public.photo_memories for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and storage_path like (select auth.uid())::text || '/%'
  );

drop policy if exists photo_memories_delete_own on public.photo_memories;
create policy photo_memories_delete_own
  on public.photo_memories for delete
  to authenticated
  using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------
-- 4. Storage: private "photo-memories" bucket (5 MB, images only)
--    Layout: <uid>/<location_id>-<epoch-ms>.<jpg|png|webp>
--
--    PRE-MIGRATION TEAM CHECK: the upsert forces any existing
--    'photo-memories' bucket private, and the policies below replace any
--    policies with the same names.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photo-memories', 'photo-memories', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists photo_memories_objects_select_own on storage.objects;
create policy photo_memories_objects_select_own
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'photo-memories'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists photo_memories_objects_insert_own on storage.objects;
create policy photo_memories_objects_insert_own
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'photo-memories'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and name ~ '^[0-9a-f-]{36}/[a-z0-9_]{3,64}-[0-9]{10,16}\.(jpg|png|webp)$'
  );

-- No UPDATE policy: photos are never overwritten in place.

drop policy if exists photo_memories_objects_delete_own on storage.objects;
create policy photo_memories_objects_delete_own
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'photo-memories'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
