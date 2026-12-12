-- =====================================================================
-- Hidden Cairo – Member 4: Security & RLS Verification Script
--
-- Run against a DEV database after applying the Member 1 and 4
-- migrations. Everything runs in one transaction and is rolled back.
-- Replace the two UUIDs with real auth.users ids from the dev project.
-- =====================================================================
begin;

\set user_a '''00000000-0000-4000-8000-00000000000a'''
\set user_b '''00000000-0000-4000-8000-00000000000b'''

-- Act as user A.
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', :user_a, 'role', 'authenticated')::text, true);

-- 1. A can record a discovery, save a landmark and add a photo memory.
insert into public.user_discoveries (user_id, location_id, quest_id)
values (:user_a::uuid, 'sultan_hassan_mosque', 'sultan_hassan_portal');
insert into public.saved_locations (user_id, location_id)
values (:user_a::uuid, 'al_muizz_street');
insert into public.photo_memories (user_id, location_id, storage_path, caption)
values (:user_a::uuid, 'saladin_citadel',
        :user_a || '/saladin_citadel-1765540000000.jpg', 'Golden hour');

-- 2. A cannot write rows for B.
do $$ begin
  begin
    insert into public.user_discoveries (user_id, location_id)
    values ('00000000-0000-4000-8000-00000000000b', 'bab_zuweila');
    raise exception 'FAIL: inserted a discovery for another user';
  exception when insufficient_privilege or check_violation then
    raise notice 'PASS: cannot insert a discovery for another user';
  end;
  begin
    insert into public.saved_locations (user_id, location_id)
    values ('00000000-0000-4000-8000-00000000000b', 'bab_zuweila');
    raise exception 'FAIL: saved a location for another user';
  exception when insufficient_privilege or check_violation then
    raise notice 'PASS: cannot save a location for another user';
  end;
end $$;

-- 3. A photo row must point inside A's own storage folder.
do $$ begin
  begin
    insert into public.photo_memories (user_id, location_id, storage_path)
    values ('00000000-0000-4000-8000-00000000000a', 'bab_zuweila',
            '00000000-0000-4000-8000-00000000000b/bab_zuweila-1765540000000.jpg');
    raise exception 'FAIL: photo path outside own folder accepted';
  exception when insufficient_privilege or check_violation then
    raise notice 'PASS: photo path must be in own folder';
  end;
end $$;

-- 4. A discovery can't be edited or deleted by the client.
do $$ begin
  begin
    update public.user_discoveries set discovered_at = now() - interval '1 year';
    raise exception 'FAIL: client rewrote a discovery date';
  exception when insufficient_privilege then
    raise notice 'PASS: discoveries are not client-updatable';
  end;
  begin
    delete from public.user_discoveries;
    raise exception 'FAIL: client deleted a discovery';
  exception when insufficient_privilege then
    raise notice 'PASS: discoveries are not client-deletable';
  end;
end $$;

-- 5. B sees none of A's data and cannot delete A's photo.
reset role;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', :user_b, 'role', 'authenticated')::text, true);
select case when (select count(*) from public.photo_memories) = 0
             and (select count(*) from public.saved_locations) = 0
             and (select count(*) from public.user_discoveries) = 0
            then 'PASS: user B sees none of user A''s data'
            else 'FAIL: user B can see user A''s data' end;
delete from public.photo_memories;  -- RLS: deletes zero rows
reset role;
select case when exists (select 1 from public.photo_memories
                          where user_id = :user_a::uuid)
            then 'PASS: user B could not delete user A''s photo'
            else 'FAIL: user A''s photo was deleted by B' end;

-- 6. Anonymous users see nothing.
set local role anon;
do $$ begin
  begin
    perform 1 from public.photo_memories;
    raise exception 'FAIL: anon can read photo_memories';
  exception when insufficient_privilege then
    raise notice 'PASS: anon cannot read photo_memories';
  end;
end $$;

rollback;
