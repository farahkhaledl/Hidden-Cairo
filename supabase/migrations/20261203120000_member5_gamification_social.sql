-- =====================================================================
-- Hidden Cairo – Member 5: Gamification & Social
--
-- Creates:
--   * public.user_gamification (1:1 with auth.users, XP/level/streak/pin)
--   * public.xp_transactions (immutable XP audit log)
--   * public.achievements & public.user_achievements
--   * public.badges & public.user_badges
--   * public.daily_challenges & public.user_daily_challenges
--   * public.notifications
--   * SECURITY DEFINER RPCs:
--       award_xp, record_daily_checkin, increment_achievement_progress,
--       advance_daily_challenge, claim_daily_challenge, pin_badge,
--       get_leaderboard, create_notification
--   * Starter Cairo-themed catalog seed (achievements, badges, challenges)
--
-- Integrates cleanly with Member 1's migration:
--   * All user rows cascade on auth.users deletion (delete_own_account).
--   * get_leaderboard exposes ONLY @username (or 'Explorer') + avatar_path,
--     matching Member 1's privacy rules in get_public_profiles.
--
-- Idempotent: safe to re-run in the Supabase SQL Editor.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Pure XP / Level helpers (mirror lib/services/xp_calculator.dart)
-- ---------------------------------------------------------------------
create or replace function public.hc_level_for_xp(p_xp integer)
returns integer
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_xp integer := greatest(coalesce(p_xp, 0), 0);
  v_level integer;
begin
  if v_xp <= 0 then
    return 1;
  end if;
  v_level := greatest(1, floor((1 + sqrt(1 + (4.0 * v_xp) / 50.0)) / 2.0)::integer);
  while (50 * v_level * (v_level + 1)) <= v_xp loop
    v_level := v_level + 1;
  end loop;
  while v_level > 1 and (50 * (v_level - 1) * v_level) > v_xp loop
    v_level := v_level - 1;
  end loop;
  return v_level;
end;
$$;

create or replace function public.hc_title_for_level(p_level integer)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when p_level <= 2 then 'Novice Wanderer'
    when p_level <= 4 then 'Alleyway Scout'
    when p_level <= 7 then 'Cairo Chronicler'
    when p_level <= 11 then 'Nile Wayfarer'
    when p_level <= 15 then 'Mamluk Scholar'
    else 'Keeper of Cairo'
  end;
$$;

-- ---------------------------------------------------------------------
-- 2. Tables
-- ---------------------------------------------------------------------
create table if not exists public.achievements (
  id           uuid primary key default gen_random_uuid(),
  code         text not null unique,
  title        text not null,
  description  text not null default '',
  category     text not null default 'exploration'
                 check (category in ('exploration', 'quests', 'photos', 'social', 'streaks')),
  icon_key     text not null default 'star',
  target_value integer not null check (target_value >= 1),
  xp_reward    integer not null default 0 check (xp_reward >= 0),
  sort_order   integer not null default 0
);

create table if not exists public.badges (
  id             uuid primary key default gen_random_uuid(),
  code           text not null unique,
  title          text not null,
  description    text not null default '',
  tier           text not null default 'bronze'
                   check (tier in ('bronze', 'silver', 'gold', 'royal')),
  icon_key       text not null default 'medal',
  achievement_id uuid references public.achievements (id) on delete set null,
  sort_order     integer not null default 0
);

create table if not exists public.user_gamification (
  user_id          uuid primary key references auth.users (id) on delete cascade,
  total_xp         integer not null default 0 check (total_xp >= 0),
  weekly_xp        integer not null default 0 check (weekly_xp >= 0),
  week_start       date not null default (date_trunc('week', now())::date),
  level            integer not null default 1 check (level >= 1),
  current_streak   integer not null default 0 check (current_streak >= 0),
  longest_streak   integer not null default 0 check (longest_streak >= 0),
  last_active_date date,
  pinned_badge_id  uuid references public.badges (id) on delete set null,
  updated_at       timestamptz not null default now()
);

create index if not exists user_gamification_total_xp_idx
  on public.user_gamification (total_xp desc);

create index if not exists user_gamification_weekly_xp_idx
  on public.user_gamification (week_start, weekly_xp desc);

create table if not exists public.xp_transactions (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  amount       integer not null check (amount > 0 and amount <= 10000),
  source       text not null,
  reference_id text,
  description  text,
  created_at   timestamptz not null default now()
);

create index if not exists xp_transactions_user_created_idx
  on public.xp_transactions (user_id, created_at desc);

create unique index if not exists xp_transactions_idempotent_ref_idx
  on public.xp_transactions (user_id, source, reference_id)
  where reference_id is not null;

create table if not exists public.user_achievements (
  user_id        uuid not null references auth.users (id) on delete cascade,
  achievement_id uuid not null references public.achievements (id) on delete cascade,
  progress       integer not null default 0 check (progress >= 0),
  unlocked_at    timestamptz,
  primary key (user_id, achievement_id)
);

create table if not exists public.user_badges (
  user_id   uuid not null references auth.users (id) on delete cascade,
  badge_id  uuid not null references public.badges (id) on delete cascade,
  earned_at timestamptz not null default now(),
  primary key (user_id, badge_id)
);

create table if not exists public.daily_challenges (
  id             uuid primary key default gen_random_uuid(),
  code           text not null,
  title          text not null,
  description    text not null default '',
  challenge_type text not null
                   check (challenge_type in (
                     'discover_landmarks', 'complete_quests', 'submit_photos',
                     'unlock_stories', 'daily_checkin'
                   )),
  target_value   integer not null check (target_value >= 1),
  xp_reward      integer not null default 25 check (xp_reward >= 0),
  active_date    date not null default current_date,
  unique (code, active_date)
);

create table if not exists public.user_daily_challenges (
  user_id      uuid not null references auth.users (id) on delete cascade,
  challenge_id uuid not null references public.daily_challenges (id) on delete cascade,
  progress     integer not null default 0 check (progress >= 0),
  completed_at timestamptz,
  claimed_at   timestamptz,
  primary key (user_id, challenge_id)
);

create table if not exists public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  type       text not null default 'system'
               check (type in (
                 'level_up', 'achievement_unlocked', 'badge_earned',
                 'streak_milestone', 'daily_challenge', 'system'
               )),
  title      text not null,
  body       text not null default '',
  payload    jsonb not null default '{}'::jsonb,
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists notifications_user_created_idx
  on public.notifications (user_id, created_at desc);

-- ---------------------------------------------------------------------
-- 3. Auto-create user_gamification row on new auth user + backfill
-- ---------------------------------------------------------------------
create or replace function public.hc_member5_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_gamification (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_gamification on auth.users;
create trigger on_auth_user_created_gamification
  after insert on auth.users
  for each row execute function public.hc_member5_handle_new_user();

insert into public.user_gamification (user_id)
select u.id from auth.users u
on conflict (user_id) do nothing;

-- ---------------------------------------------------------------------
-- 4. Privileges & Row Level Security
-- ---------------------------------------------------------------------
alter table public.achievements enable row level security;
alter table public.badges enable row level security;
alter table public.daily_challenges enable row level security;
alter table public.user_gamification enable row level security;
alter table public.xp_transactions enable row level security;
alter table public.user_achievements enable row level security;
alter table public.user_badges enable row level security;
alter table public.user_daily_challenges enable row level security;
alter table public.notifications enable row level security;

-- Revoke broad defaults
revoke all on public.achievements from anon, authenticated;
revoke all on public.badges from anon, authenticated;
revoke all on public.daily_challenges from anon, authenticated;
revoke all on public.user_gamification from anon, authenticated;
revoke all on public.xp_transactions from anon, authenticated;
revoke all on public.user_achievements from anon, authenticated;
revoke all on public.user_badges from anon, authenticated;
revoke all on public.user_daily_challenges from anon, authenticated;
revoke all on public.notifications from anon, authenticated;

-- Read-only catalog access for authenticated users
grant select on public.achievements to authenticated;
grant select on public.badges to authenticated;
grant select on public.daily_challenges to authenticated;

-- Own-row read access (mutations go through SECURITY DEFINER RPCs)
grant select on public.user_gamification to authenticated;
grant select on public.xp_transactions to authenticated;
grant select on public.user_achievements to authenticated;
grant select on public.user_badges to authenticated;
grant select on public.user_daily_challenges to authenticated;

-- Notifications: users may read, mark read, or dismiss their own
grant select, delete on public.notifications to authenticated;
grant update (is_read) on public.notifications to authenticated;

-- Policies: catalogs
drop policy if exists achievements_select_auth on public.achievements;
create policy achievements_select_auth
  on public.achievements for select to authenticated using (true);

drop policy if exists badges_select_auth on public.badges;
create policy badges_select_auth
  on public.badges for select to authenticated using (true);

drop policy if exists daily_challenges_select_auth on public.daily_challenges;
create policy daily_challenges_select_auth
  on public.daily_challenges for select to authenticated using (true);

-- Policies: own user rows
drop policy if exists user_gamification_select_own on public.user_gamification;
create policy user_gamification_select_own
  on public.user_gamification for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists xp_transactions_select_own on public.xp_transactions;
create policy xp_transactions_select_own
  on public.xp_transactions for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists user_achievements_select_own on public.user_achievements;
create policy user_achievements_select_own
  on public.user_achievements for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists user_badges_select_own on public.user_badges;
create policy user_badges_select_own
  on public.user_badges for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists user_daily_challenges_select_own on public.user_daily_challenges;
create policy user_daily_challenges_select_own
  on public.user_daily_challenges for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists notifications_select_own on public.notifications;
create policy notifications_select_own
  on public.notifications for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists notifications_update_own on public.notifications;
create policy notifications_update_own
  on public.notifications for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists notifications_delete_own on public.notifications;
create policy notifications_delete_own
  on public.notifications for delete to authenticated
  using ((select auth.uid()) = user_id);

-- ---------------------------------------------------------------------
-- 5. SECURITY DEFINER RPCs
-- ---------------------------------------------------------------------

-- 5a. Award XP atomically (idempotent when p_reference_id is provided)
create or replace function public.award_xp(
  p_amount       integer,
  p_source       text,
  p_reference_id text default null,
  p_description  text default null
)
returns public.user_gamification
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid        uuid := (select auth.uid());
  v_amount     integer := least(greatest(coalesce(p_amount, 0), 0), 10000);
  v_week_start date := date_trunc('week', now())::date;
  v_row        public.user_gamification;
  v_old_level  integer;
  v_new_level  integer;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;

  insert into public.user_gamification (user_id, week_start)
  values (v_uid, v_week_start)
  on conflict (user_id) do nothing;

  select * into v_row
  from public.user_gamification
  where user_id = v_uid
  for update;

  if v_amount <= 0 then
    return v_row;
  end if;

  -- Idempotency check for duplicate client retries
  if p_reference_id is not null and exists (
    select 1 from public.xp_transactions t
    where t.user_id = v_uid
      and t.source = p_source
      and t.reference_id = p_reference_id
  ) then
    return v_row;
  end if;

  insert into public.xp_transactions (user_id, amount, source, reference_id, description)
  values (v_uid, v_amount, coalesce(nullif(btrim(p_source), ''), 'other'), p_reference_id, p_description);

  v_old_level := v_row.level;
  v_row.total_xp := v_row.total_xp + v_amount;
  if v_row.week_start = v_week_start then
    v_row.weekly_xp := v_row.weekly_xp + v_amount;
  else
    v_row.week_start := v_week_start;
    v_row.weekly_xp := v_amount;
  end if;
  v_new_level := public.hc_level_for_xp(v_row.total_xp);
  v_row.level := v_new_level;
  v_row.updated_at := now();

  update public.user_gamification
  set total_xp = v_row.total_xp,
      weekly_xp = v_row.weekly_xp,
      week_start = v_row.week_start,
      level = v_row.level,
      updated_at = v_row.updated_at
  where user_id = v_uid;

  if v_new_level > v_old_level then
    insert into public.notifications (user_id, type, title, body, payload)
    values (
      v_uid,
      'level_up',
      'Level ' || v_new_level || ' Reached!',
      'You are now a ' || public.hc_title_for_level(v_new_level) || '.',
      jsonb_build_object('level', v_new_level, 'title', public.hc_title_for_level(v_new_level))
    );
  end if;

  return v_row;
end;
$$;

-- 5b. Record daily check-in and evaluate streak + milestone bonus
create or replace function public.record_daily_checkin()
returns public.user_gamification
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid        uuid := (select auth.uid());
  v_today      date := current_date;
  v_row        public.user_gamification;
  v_new_streak integer;
  v_bonus_xp   integer := 15;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;

  insert into public.user_gamification (user_id)
  values (v_uid)
  on conflict (user_id) do nothing;

  select * into v_row
  from public.user_gamification
  where user_id = v_uid
  for update;

  if v_row.last_active_date = v_today then
    return v_row;
  end if;

  if v_row.last_active_date = (v_today - 1) then
    v_new_streak := v_row.current_streak + 1;
  else
    v_new_streak := 1;
  end if;

  update public.user_gamification
  set current_streak = v_new_streak,
      longest_streak = greatest(longest_streak, v_new_streak),
      last_active_date = v_today,
      updated_at = now()
  where user_id = v_uid;

  perform public.award_xp(
    v_bonus_xp,
    'daily_checkin',
    'checkin:' || v_today::text,
    'Daily Explorer Check-In'
  );

  if v_new_streak in (3, 7, 14, 30, 60, 100) then
    perform public.award_xp(
      v_new_streak * 10,
      'streak_bonus',
      'streak_milestone:' || v_new_streak::text || ':' || v_today::text,
      v_new_streak || '-Day Streak Milestone!'
    );
    insert into public.notifications (user_id, type, title, body, payload)
    values (
      v_uid,
      'streak_milestone',
      v_new_streak || '-Day Streak!',
      'You explored Cairo ' || v_new_streak || ' days in a row.',
      jsonb_build_object('streak', v_new_streak)
    );
  end if;

  select * into v_row from public.user_gamification where user_id = v_uid;
  return v_row;
end;
$$;

-- 5c. Increment achievement progress; auto-unlock achievement & linked badge
create or replace function public.increment_achievement_progress(
  p_code  text,
  p_delta integer default 1
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid      uuid := (select auth.uid());
  v_ach      public.achievements;
  v_prog     integer;
  v_unlocked timestamptz;
  v_newly    boolean := false;
  v_badge    public.badges;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if coalesce(p_delta, 0) <= 0 then
    return false;
  end if;

  select * into v_ach from public.achievements where code = p_code;
  if not found then
    return false;
  end if;

  insert into public.user_achievements (user_id, achievement_id, progress)
  values (v_uid, v_ach.id, 0)
  on conflict (user_id, achievement_id) do nothing;

  select progress, unlocked_at into v_prog, v_unlocked
  from public.user_achievements
  where user_id = v_uid and achievement_id = v_ach.id
  for update;

  v_prog := least(v_ach.target_value, v_prog + p_delta);

  if v_unlocked is null and v_prog >= v_ach.target_value then
    v_unlocked := now();
    v_newly := true;
  end if;

  update public.user_achievements
  set progress = v_prog,
      unlocked_at = v_unlocked
  where user_id = v_uid and achievement_id = v_ach.id;

  if v_newly then
    if v_ach.xp_reward > 0 then
      perform public.award_xp(
        v_ach.xp_reward,
        'achievement_bonus',
        'achievement:' || v_ach.code,
        'Unlocked achievement: ' || v_ach.title
      );
    end if;

    insert into public.notifications (user_id, type, title, body, payload)
    values (
      v_uid,
      'achievement_unlocked',
      'Achievement Unlocked: ' || v_ach.title,
      v_ach.description,
      jsonb_build_object('achievement_code', v_ach.code, 'xp_reward', v_ach.xp_reward)
    );

    -- Award any badge linked to this achievement
    for v_badge in
      select * from public.badges where achievement_id = v_ach.id
    loop
      insert into public.user_badges (user_id, badge_id)
      values (v_uid, v_badge.id)
      on conflict (user_id, badge_id) do nothing;

      insert into public.notifications (user_id, type, title, body, payload)
      values (
        v_uid,
        'badge_earned',
        'Badge Earned: ' || v_badge.title,
        v_badge.description,
        jsonb_build_object('badge_code', v_badge.code, 'tier', v_badge.tier)
      );
    end loop;
  end if;

  return v_newly;
end;
$$;

-- 5d. Advance daily challenges matching an action type
create or replace function public.advance_daily_challenge(
  p_challenge_type text,
  p_delta          integer default 1
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid   uuid := (select auth.uid());
  v_ch    public.daily_challenges;
  v_prog  integer;
  v_done  timestamptz;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if coalesce(p_delta, 0) <= 0 then
    return;
  end if;

  for v_ch in
    select * from public.daily_challenges
    where challenge_type = p_challenge_type
      and active_date = current_date
  loop
    insert into public.user_daily_challenges (user_id, challenge_id, progress)
    values (v_uid, v_ch.id, 0)
    on conflict (user_id, challenge_id) do nothing;

    select progress, completed_at into v_prog, v_done
    from public.user_daily_challenges
    where user_id = v_uid and challenge_id = v_ch.id
    for update;

    v_prog := least(v_ch.target_value, v_prog + p_delta);
    if v_done is null and v_prog >= v_ch.target_value then
      v_done := now();
      insert into public.notifications (user_id, type, title, body, payload)
      values (
        v_uid,
        'daily_challenge',
        'Daily Challenge Complete!',
        'Claim your +' || v_ch.xp_reward || ' XP reward for ' || v_ch.title || '.',
        jsonb_build_object('challenge_id', v_ch.id)
      );
    end if;

    update public.user_daily_challenges
    set progress = v_prog, completed_at = v_done
    where user_id = v_uid and challenge_id = v_ch.id;
  end loop;
end;
$$;

-- 5e. Claim a completed daily challenge reward (exactly once)
create or replace function public.claim_daily_challenge(p_challenge_id uuid)
returns public.user_gamification
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid  uuid := (select auth.uid());
  v_ch   public.daily_challenges;
  v_udc  public.user_daily_challenges;
  v_row  public.user_gamification;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;

  select * into v_ch from public.daily_challenges where id = p_challenge_id;
  if not found then
    raise exception 'challenge not found' using errcode = 'P0002';
  end if;

  select * into v_udc
  from public.user_daily_challenges
  where user_id = v_uid and challenge_id = p_challenge_id
  for update;

  if not found or (v_udc.completed_at is null and v_udc.progress < v_ch.target_value) then
    raise exception 'challenge not completed' using errcode = 'P0001';
  end if;

  if v_udc.claimed_at is not null then
    raise exception 'challenge already claimed' using errcode = 'P0001';
  end if;

  update public.user_daily_challenges
  set claimed_at = now(),
      completed_at = coalesce(completed_at, now())
  where user_id = v_uid and challenge_id = p_challenge_id;

  v_row := public.award_xp(
    v_ch.xp_reward,
    'daily_challenge',
    'daily_challenge:' || v_ch.id::text,
    'Completed daily challenge: ' || v_ch.title
  );

  return v_row;
end;
$$;

-- 5f. Pin an earned badge to the explorer's profile
create or replace function public.pin_badge(p_badge_id uuid)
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

  if p_badge_id is not null and not exists (
    select 1 from public.user_badges
    where user_id = v_uid and badge_id = p_badge_id
  ) then
    raise exception 'badge not earned' using errcode = '42501';
  end if;

  insert into public.user_gamification (user_id, pinned_badge_id)
  values (v_uid, p_badge_id)
  on conflict (user_id) do update
    set pinned_badge_id = excluded.pinned_badge_id,
        updated_at = now();
end;
$$;

-- 5g. Leaderboard RPC (privacy-safe: exposes @username / 'Explorer' + avatar_path only)
create or replace function public.get_leaderboard(
  p_period text default 'all_time',
  p_limit  integer default 50
)
returns table (
  rank              bigint,
  user_id           uuid,
  display_name      text,
  avatar_path       text,
  xp                integer,
  level             integer,
  pinned_badge_code text
)
language sql
stable
security definer
set search_path = ''
as $$
  with current_week as (
    select date_trunc('week', now())::date as ws
  ),
  scored as (
    select
      g.user_id,
      coalesce('@' || p.username, 'Explorer') as display_name,
      p.avatar_path,
      case
        when p_period = 'weekly' then
          case when g.week_start = (select ws from current_week) then g.weekly_xp else 0 end
        else g.total_xp
      end as xp,
      g.level,
      b.code as pinned_badge_code
    from public.user_gamification g
    left join public.profiles p on p.id = g.user_id
    left join public.badges b on b.id = g.pinned_badge_id
    where (select auth.uid()) is not null
  )
  select
    row_number() over (order by s.xp desc, s.level desc, s.user_id asc) as rank,
    s.user_id,
    s.display_name,
    s.avatar_path,
    s.xp,
    s.level,
    s.pinned_badge_code
  from scored s
  order by rank asc
  limit least(greatest(coalesce(p_limit, 50), 1), 100);
$$;

-- 5h. Create a notification for the signed-in user
create or replace function public.create_notification(
  p_type    text,
  p_title   text,
  p_body    text default '',
  p_payload jsonb default '{}'::jsonb
)
returns public.notifications
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_row public.notifications;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  insert into public.notifications (user_id, type, title, body, payload)
  values (
    v_uid,
    case
      when p_type in ('level_up','achievement_unlocked','badge_earned','streak_milestone','daily_challenge','system')
      then p_type else 'system'
    end,
    left(coalesce(nullif(btrim(p_title), ''), 'Notification'), 140),
    left(coalesce(p_body, ''), 500),
    coalesce(p_payload, '{}'::jsonb)
  )
  returning * into v_row;
  return v_row;
end;
$$;

-- Lock down RPC execution to authenticated users only
revoke all on function public.hc_member5_handle_new_user() from public, anon, authenticated;
revoke all on function public.award_xp(integer, text, text, text) from public, anon;
revoke all on function public.record_daily_checkin() from public, anon;
revoke all on function public.increment_achievement_progress(text, integer) from public, anon;
revoke all on function public.advance_daily_challenge(text, integer) from public, anon;
revoke all on function public.claim_daily_challenge(uuid) from public, anon;
revoke all on function public.pin_badge(uuid) from public, anon;
revoke all on function public.get_leaderboard(text, integer) from public, anon;
revoke all on function public.create_notification(text, text, text, jsonb) from public, anon;

grant execute on function public.award_xp(integer, text, text, text) to authenticated;
grant execute on function public.record_daily_checkin() to authenticated;
grant execute on function public.increment_achievement_progress(text, integer) to authenticated;
grant execute on function public.advance_daily_challenge(text, integer) to authenticated;
grant execute on function public.claim_daily_challenge(uuid) to authenticated;
grant execute on function public.pin_badge(uuid) to authenticated;
grant execute on function public.get_leaderboard(text, integer) to authenticated;
grant execute on function public.create_notification(text, text, text, jsonb) to authenticated;

-- ---------------------------------------------------------------------
-- 6. Starter Cairo-themed catalog seed (idempotent)
-- ---------------------------------------------------------------------
insert into public.achievements (code, title, description, category, icon_key, target_value, xp_reward, sort_order)
values
  ('first_footsteps',  'First Footsteps',    'Discover 3 hidden historical landmarks in Cairo.', 'exploration', 'compass', 3, 100, 1),
  ('quest_seeker',     'Quest Seeker',       'Complete 2 cultural quests across Old Cairo.',     'quests',      'key',     2, 150, 2),
  ('lens_of_cairo',    'Lens of Cairo',      'Submit 3 verified photo challenges.',              'photos',      'camera',  3, 120, 3),
  ('story_keeper',     'Story Keeper',       'Unlock 4 historical stories in your journal.',     'exploration', 'scroll',  4, 120, 4),
  ('week_wanderer',    'Seven Nights',       'Keep an active exploration streak for 7 days.',    'streaks',     'flame',   7, 200, 5),
  ('social_trailhead', 'Cairo Vanguard',     'Reach Level 5 and climb the explorer ranks.',      'social',      'crown',   5, 250, 6)
on conflict (code) do nothing;

insert into public.badges (code, title, description, tier, icon_key, achievement_id, sort_order)
values
  ('muizz_walker',   'Al-Muizz Walker',    'Awarded for uncovering your first Cairo landmarks.',  'bronze', 'compass', (select id from public.achievements where code = 'first_footsteps'), 1),
  ('citadel_solver', 'Citadel Solver',     'Master of Old Cairo riddles and quests.',             'silver', 'key',     (select id from public.achievements where code = 'quest_seeker'), 2),
  ('sphinx_eye',     'Eye of the Sphinx',  'Captured Cairo''s hidden architectural wonders.',     'gold',   'camera',  (select id from public.achievements where code = 'lens_of_cairo'), 3),
  ('nile_scribe',    'Nile Scribe',        'Preserved forgotten stories of Islamic Cairo.',       'silver', 'scroll',  (select id from public.achievements where code = 'story_keeper'), 4),
  ('eternal_flame',  'Eternal Flame',      'Maintained a 7-day exploration streak.',              'gold',   'flame',   (select id from public.achievements where code = 'week_wanderer'), 5),
  ('cairo_keeper',   'Keeper of Cairo',    'An elite explorer celebrated on the leaderboard.',    'royal',  'crown',   (select id from public.achievements where code = 'social_trailhead'), 6)
on conflict (code) do nothing;

insert into public.daily_challenges (code, title, description, challenge_type, target_value, xp_reward, active_date)
values
  ('daily_discover_2', 'Alleyway Discovery', 'Discover 2 historical landmarks today.',   'discover_landmarks', 2, 60,  current_date),
  ('daily_quest_1',    'Riddle of the Day',  'Complete 1 cultural quest today.',         'complete_quests',    1, 100, current_date),
  ('daily_photo_1',    'Golden Hour Shot',   'Submit 1 photo challenge today.',          'submit_photos',      1, 50,  current_date)
on conflict (code, active_date) do nothing;

