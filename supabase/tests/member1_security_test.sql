-- Security tests for Member 1 (profiles RLS + avatars storage policies).
-- Run against a LOCAL stack only:   supabase start && supabase test db
-- Everything runs in a transaction and is rolled back.

begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

-- Two users. The sign-up trigger must create their profiles.
insert into auth.users (id, email, aud, role, raw_user_meta_data)
values
  ('11111111-1111-4111-8111-111111111111', 'alice@test.local', 'authenticated', 'authenticated', '{"full_name":"Alice Explorer"}'),
  ('22222222-2222-4222-8222-222222222222', 'bob@test.local',   'authenticated', 'authenticated', '{"full_name":"x"}');

select is((select count(*)::int from public.profiles
           where id in ('11111111-1111-4111-8111-111111111111','22222222-2222-4222-8222-222222222222')),
          2, 'trigger creates a profile per new user');
select is((select full_name from public.profiles where id = '11111111-1111-4111-8111-111111111111'),
          'Alice Explorer', 'full_name copied from sign-up metadata');
select is((select full_name from public.profiles where id = '22222222-2222-4222-8222-222222222222'),
          null, 'invalid sign-up name is dropped instead of failing sign-up');

-- ---- Anonymous ------------------------------------------------------
set local role anon;
select throws_ok($$ select * from public.profiles $$, '42501', null,
  'anon cannot read profiles at all');

-- ---- Signed in as Alice --------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}', true);

select is((select count(*)::int from public.profiles), 1,
  'a user sees only their own profile');
select is((select count(*)::int from public.profiles
           where id = '22222222-2222-4222-8222-222222222222'), 0,
  'cannot read another user''s profile (IDOR)');

update public.profiles set full_name = 'Hacked' where id = '22222222-2222-4222-8222-222222222222';
reset role;
select is((select full_name from public.profiles where id = '22222222-2222-4222-8222-222222222222'),
          null, 'cannot modify another user''s profile');
set local role authenticated;

select is((select display_name from public.get_public_profiles(
             array['11111111-1111-4111-8111-111111111111']::uuid[])),
          'Explorer', 'public profile without username never exposes any part of full_name');

select lives_ok($$ update public.profiles set full_name = 'Alice B', username = 'alice_b'
                   where id = '11111111-1111-4111-8111-111111111111' $$,
  'can update own name and username');

select throws_ok($$ update public.profiles set id = '22222222-2222-4222-8222-222222222222'
                    where id = '11111111-1111-4111-8111-111111111111' $$,
  '42501', null, 'cannot change own id (column privilege)');

select throws_ok($$ update public.profiles set username = 'Bad Name!'
                    where id = '11111111-1111-4111-8111-111111111111' $$,
  '23514', null, 'invalid username rejected by CHECK');

select throws_ok($$ update public.profiles
                    set avatar_path = '22222222-2222-4222-8222-222222222222/1700000000000.jpg'
                    where id = '11111111-1111-4111-8111-111111111111' $$,
  '23514', null, 'cannot point avatar at another user''s folder');

select throws_ok($$ insert into public.profiles (id) values (gen_random_uuid()) $$,
  '42501', null, 'cannot insert profiles directly');

select ok(public.is_username_available('free_name'), 'free username reported available');

-- Storage: own folder allowed, other folder denied
select lives_ok($$ insert into storage.objects (bucket_id, name)
                   values ('avatars', '11111111-1111-4111-8111-111111111111/1700000000000.jpg') $$,
  'can upload into own avatar folder');

select throws_ok($$ insert into storage.objects (bucket_id, name)
                    values ('avatars', '22222222-2222-4222-8222-222222222222/1700000000000.jpg') $$,
  '42501', null, 'cannot upload into another user''s folder');

select throws_ok($$ insert into storage.objects (bucket_id, name)
                    values ('avatars', '11111111-1111-4111-8111-111111111111/evil.svg') $$,
  '42501', null, 'unexpected file names/extensions are rejected');

select * from finish();
rollback;
