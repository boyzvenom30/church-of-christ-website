-- ============================================================================
-- Fix shifted phone / age / dob columns in public.members
-- Run in Supabase Dashboard -> SQL Editor -> New Query if needed
-- (dashboard.html also auto-repairs these rows once loaded by an admin)
-- ============================================================================

begin;

-- 1. Rows where phone shifted into age AND age shifted into dob (e.g. A. SESALIA)
update public.members
set
  phone = trim(age),
  age = trim(dob),
  dob = ''
where coalesce(trim(phone), '') = ''
  and trim(age) ~ '^\d{7,}(?:\s*[,/]\s*\d{7,})*$'
  and trim(dob) ~ '^\d{1,3}$';

-- 2. Rows where phone shifted into age (e.g. METILDA, GEORGE, MARY MCDONALD, etc.)
update public.members
set
  phone = trim(age),
  age = ''
where coalesce(trim(phone), '') = ''
  and trim(age) ~ '^\d{7,}(?:\s*[,/]\s*\d{7,})*$';

-- 3. Rows where age shifted into dob (e.g. A. PRIYA PRISCILLA)
update public.members
set
  age = trim(dob),
  dob = ''
where coalesce(trim(age), '') = ''
  and trim(dob) ~ '^\d{1,3}$';

commit;

-- Verify: should return 0 rows
select id, family_no, name, phone, age, dob
from public.members
where trim(age) ~ '^\d{7,}'
   or trim(dob) ~ '^\d{1,3}$';
