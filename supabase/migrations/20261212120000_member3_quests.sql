-- =====================================================================
-- Hidden Cairo – Member 3: Quests & Challenges
--
-- Creates:
--   * public.quest_progress           (one row per user + quest)
--   * public.quest_photo_submissions  (photo challenge submissions, reviewed
--                                      by a moderator; never auto-verified)
--   * guard trigger: a completed quest can't be "un-completed", and a granted
--     reward flag can't be reset
--   * private "quest-photos" storage bucket + per-user folder policies
--
-- Quest content (titles, clues, questions) is static in the app
-- (lib/core/constants/cairo_quests.dart), keyed by stable quest ids, so no
-- catalog table is needed. XP is NOT written here: the app calls Member 5's
-- award_xp RPC with reference 'quest:<id>', which ignores repeats.
--
-- Requires the Member 1 and Member 5 migrations. Idempotent: safe to re-run.
-- Apply to a NON-production project first.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Tables
-- ---------------------------------------------------------------------
create table if not exists public.quest_progress (
  user_id      uuid not null references auth.users (id) on delete cascade,
  quest_id     text not null check (quest_id ~ '^[a-z0-9_]{3,64}$'),
  status       text not null default 'in_progress'
                 check (status in ('in_progress', 'completed')),
  current_step integer not null default 0 check (current_step between 0 and 50),
  step_results jsonb not null default '{}'::jsonb
                 check (jsonb_typeof(step_results) = 'object'
                        and pg_column_size(step_results) < 32768),
  xp_granted   boolean not null default false,
  started_at   timestamptz not null default now(),
  completed_at timestamptz,
  updated_at   timestamptz not null default now(),
  primary key (user_id, quest_id)
);

create table if not exists public.quest_photo_submissions (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid()
                  references auth.users (id) on delete cascade,
  quest_id      text not null check (quest_id ~ '^[a-z0-9_]{3,64}$'),
  step_id       text not null check (step_id ~ '^[a-z0-9_]{1,64}$'),
  storage_path  text not null,
  review_status text not null default 'pending_review'
                  check (review_status in ('pending_review', 'approved', 'rejected')),
  created_at    timestamptz not null default now(),
  reviewed_at   timestamptz,
  unique (user_id, quest_id, step_id)
);

create index if not exists quest_photo_submissions_review_idx
  on public.quest_photo_submissions (review_status, created_at);

-- ---------------------------------------------------------------------
-- 2. Guard trigger on quest_progress
-- ---------------------------------------------------------------------
create or replace function public.hc_member3_guard_progress()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  if tg_op = 'UPDATE' then
    -- Identity and start time never change, even though the upsert sends them.
    new.user_id := old.user_id;
    new.quest_id := old.quest_id;
    new.started_at := old.started_at;
    if old.status = 'completed' then
      new.status := 'completed';
      new.completed_at := old.completed_at;
      new.current_step := old.current_step;
    end if;
    if old.xp_granted then
      new.xp_granted := true;
    end if;
  end if;
  if new.status = 'completed' and new.completed_at is null then
    new.completed_at := now();
  end if;
  return new;
end;
$$;

drop trigger if exists quest_progress_guard on public.quest_progress;
create trigger quest_progress_guard
  before insert or update on public.quest_progress
  for each row execute function public.hc_member3_guard_progress();

-- ---------------------------------------------------------------------
-- 3. Privileges + Row Level Security
-- ---------------------------------------------------------------------
alter table public.quest_progress enable row level security;
alter table public.quest_photo_submissions enable row level security;

revoke all on public.quest_progress from anon, authenticated;
revoke all on public.quest_photo_submissions from anon, authenticated;

grant select on public.quest_progress to authenticated;
grant insert (user_id, quest_id, status, current_step, step_results,
              xp_granted, started_at, completed_at)
  on public.quest_progress to authenticated;
-- The app saves with an upsert, whose ON CONFLICT DO UPDATE sets every column
-- it sent, so those columns need UPDATE too. The guard trigger keeps
-- user_id, quest_id and started_at unchanged, and RLS pins user_id.
grant update (user_id, quest_id, status, current_step, step_results,
              xp_granted, started_at, completed_at)
  on public.quest_progress to authenticated;
-- No DELETE: rows go away with the account (on delete cascade).

grant select on public.quest_photo_submissions to authenticated;
-- Clients choose only these columns; user_id defaults to auth.uid() and
-- review_status stays 'pending_review' until a moderator changes it.
grant insert (quest_id, step_id, storage_path)
  on public.quest_photo_submissions to authenticated;

drop policy if exists quest_progress_select_own on public.quest_progress;
create policy quest_progress_select_own
  on public.quest_progress for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists quest_progress_insert_own on public.quest_progress;
create policy quest_progress_insert_own
  on public.quest_progress for insert
  to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists quest_progress_update_own on public.quest_progress;
create policy quest_progress_update_own
  on public.quest_progress for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists quest_photo_submissions_select_own on public.quest_photo_submissions;
create policy quest_photo_submissions_select_own
  on public.quest_photo_submissions for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists quest_photo_submissions_insert_own on public.quest_photo_submissions;
create policy quest_photo_submissions_insert_own
  on public.quest_photo_submissions for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and storage_path like (select auth.uid())::text || '/' || quest_id || '/%'
  );

revoke all on function public.hc_member3_guard_progress() from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- 4. Storage: private "quest-photos" bucket (5 MB, images only)
--    Layout: <uid>/<quest_id>/<step_id>-<epoch-ms>.<jpg|png|webp>
--
--    PRE-MIGRATION TEAM CHECK: the upsert forces any existing
--    'quest-photos' bucket private, and the policies below replace any
--    policies with the same names.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('quest-photos', 'quest-photos', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists quest_photos_select_own on storage.objects;
create policy quest_photos_select_own
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'quest-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists quest_photos_insert_own on storage.objects;
create policy quest_photos_insert_own
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'quest-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and name ~ '^[0-9a-f-]{36}/[a-z0-9_]{3,64}/[a-z0-9_]{1,64}-[0-9]{10,16}\.(jpg|png|webp)$'
  );

-- No UPDATE policy: photos are never overwritten in place.

drop policy if exists quest_photos_delete_own on storage.objects;
create policy quest_photos_delete_own
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'quest-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
