-- =====================================================================
-- Hidden Cairo – Member 3: Security & RLS Verification Script
--
-- Run against a DEV database after applying the Member 1, 5 and 3
-- migrations. Everything runs in one transaction and is rolled back.
-- Replace the two UUIDs with real auth.users ids from the dev project.
-- =====================================================================
begin;

-- Two existing dev users (edit these).
\set user_a '''00000000-0000-4000-8000-00000000000a'''
\set user_b '''00000000-0000-4000-8000-00000000000b'''

-- Act as user A.
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', :user_a, 'role', 'authenticated')::text, true);

-- 1. A can create and update their own progress.
insert into public.quest_progress (user_id, quest_id, status, current_step)
values (:user_a::uuid, 'sultan_hassan_portal', 'in_progress', 0);
update public.quest_progress set current_step = 1
 where user_id = :user_a::uuid and quest_id = 'sultan_hassan_portal';

-- 2. A cannot write a row for B (expect: new row violates RLS).
do $$ begin
  begin
    insert into public.quest_progress (user_id, quest_id)
    values ('00000000-0000-4000-8000-00000000000b', 'citadel_seat_of_power');
    raise exception 'FAIL: inserted progress for another user';
  exception when insufficient_privilege or check_violation then
    raise notice 'PASS: cannot insert progress for another user';
  end;
end $$;

-- 3. Completed quests stay completed and xp_granted can't be reset.
update public.quest_progress
   set status = 'completed', xp_granted = true
 where user_id = :user_a::uuid and quest_id = 'sultan_hassan_portal';
update public.quest_progress
   set status = 'in_progress', xp_granted = false, current_step = 0
 where user_id = :user_a::uuid and quest_id = 'sultan_hassan_portal';
select case when status = 'completed' and xp_granted
            then 'PASS: completion is permanent'
            else 'FAIL: completion was reverted' end
  from public.quest_progress
 where user_id = :user_a::uuid and quest_id = 'sultan_hassan_portal';

-- 4. A cannot approve their own photo (no UPDATE grant on review_status).
insert into public.quest_photo_submissions (quest_id, step_id, storage_path)
values ('sultan_hassan_portal', 'portal_photo',
        :user_a || '/sultan_hassan_portal/portal_photo-1765540000000.jpg');
do $$ begin
  begin
    update public.quest_photo_submissions set review_status = 'approved';
    raise exception 'FAIL: client approved its own photo';
  exception when insufficient_privilege then
    raise notice 'PASS: review_status is not client-writable';
  end;
end $$;

-- 5. A cannot point a submission at someone else's folder.
do $$ begin
  begin
    insert into public.quest_photo_submissions (quest_id, step_id, storage_path)
    values ('citadel_seat_of_power', 'muhammad_ali_photo',
            '00000000-0000-4000-8000-00000000000b/citadel_seat_of_power/x-1765540000000.jpg');
    raise exception 'FAIL: submission path outside own folder accepted';
  exception when insufficient_privilege or check_violation then
    raise notice 'PASS: submission path must be in own folder';
  end;
end $$;

-- 6. Anonymous users see nothing.
reset role;
set local role anon;
do $$ begin
  begin
    perform 1 from public.quest_progress;
    raise exception 'FAIL: anon can read quest_progress';
  exception when insufficient_privilege then
    raise notice 'PASS: anon cannot read quest_progress';
  end;
end $$;

rollback;
