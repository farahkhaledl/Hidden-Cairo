-- =====================================================================
-- Hidden Cairo – Member 5: Security & RLS Verification Script
--
-- Run inside a transaction (rolls back cleanly) against a dev Supabase
-- database after applying both Member 1 and Member 5 migrations.
-- =====================================================================
begin;

-- 1. Verify xp-to-level SQL helper matches Dart XpCalculator formula
do $$
begin
  assert public.hc_level_for_xp(0) = 1, '0 XP should be level 1';
  assert public.hc_level_for_xp(99) = 1, '99 XP should be level 1';
  assert public.hc_level_for_xp(100) = 2, '100 XP should be level 2';
  assert public.hc_level_for_xp(299) = 2, '299 XP should be level 2';
  assert public.hc_level_for_xp(300) = 3, '300 XP should be level 3';
  assert public.hc_level_for_xp(1000) = 5, '1000 XP should be level 5';
end;
$$;

-- 2. Verify authenticated role cannot directly UPDATE user_gamification or INSERT xp_transactions
do $$
declare
  v_can_update boolean;
  v_can_insert boolean;
begin
  select has_table_privilege('authenticated', 'public.user_gamification', 'UPDATE') into v_can_update;
  select has_table_privilege('authenticated', 'public.xp_transactions', 'INSERT') into v_can_insert;
  assert not v_can_update, 'authenticated must NOT have direct UPDATE on user_gamification';
  assert not v_can_insert, 'authenticated must NOT have direct INSERT on xp_transactions';
end;
$$;

-- 3. Verify anon role has zero access to Member 5 tables and RPCs
do $$
begin
  assert not has_table_privilege('anon', 'public.user_gamification', 'SELECT');
  assert not has_table_privilege('anon', 'public.notifications', 'SELECT');
  assert not has_function_privilege('anon', 'public.award_xp(integer, text, text, text)', 'EXECUTE');
  assert not has_function_privilege('anon', 'public.get_leaderboard(text, integer)', 'EXECUTE');
end;
$$;

-- 4. Verify get_leaderboard signature does NOT return email or full_name columns
do $$
declare
  v_args text;
begin
  select pg_get_function_result('public.get_leaderboard(text, integer)'::regprocedure) into v_args;
  assert position('email' in v_args) = 0, 'get_leaderboard must never expose email';
  assert position('full_name' in v_args) = 0, 'get_leaderboard must never expose full_name';
end;
$$;

rollback;

