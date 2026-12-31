-- ============================================================================
-- Church of Christ (Kumaran Nagar) - Admin-Only Member Directory Schema
-- Run this once in your Supabase Dashboard -> SQL Editor -> New Query
-- ============================================================================

-- 1. Admin allowlist table (only emails in this table can access member data)
create table if not exists public.admins (
  email text primary key,
  full_name text,
  created_at timestamptz not null default now()
);

-- 2. Members directory table
create table if not exists public.members (
  id bigint generated always as identity primary key,
  family_no text default '',
  name text not null,
  family_group text default '',
  relationship text default '',
  permanent_address text default '',
  temporary_address text default '',
  address text default '',
  phone text default '',
  age text default '',
  dob text default '',
  spiritual_birthday text default '',
  wedding_day text default '',
  personal_id text default '',
  role text default 'Member',
  notes text default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Safe upgrade if public.members already exists from an earlier setup
alter table public.members add column if not exists family_no text default '';
alter table public.members add column if not exists relationship text default '';
alter table public.members add column if not exists permanent_address text default '';
alter table public.members add column if not exists temporary_address text default '';
alter table public.members add column if not exists age text default '';
alter table public.members add column if not exists dob text default '';
alter table public.members add column if not exists spiritual_birthday text default '';
alter table public.members add column if not exists wedding_day text default '';
alter table public.members add column if not exists personal_id text default '';

-- Keep updated_at current automatically on edits
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists members_set_updated_at on public.members;
create trigger members_set_updated_at
  before update on public.members
  for each row
  execute function public.set_updated_at();

-- 3. Helper function verifying the signed-in user is in public.admins
create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from public.admins
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

-- 4. Enable strict Row-Level Security (RLS)
alter table public.admins enable row level security;
alter table public.members enable row level security;

-- Drop old policies if re-running
drop policy if exists "Admins can view own admin row" on public.admins;
drop policy if exists "Admins can read members" on public.members;
drop policy if exists "Admins can insert members" on public.members;
drop policy if exists "Admins can update members" on public.members;
drop policy if exists "Admins can delete members" on public.members;

-- Only allow authenticated users to read their own row in public.admins
create policy "Admins can view own admin row"
  on public.admins
  for select
  to authenticated
  using (lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')));

-- Only verified admins can read, add, edit, or delete member records
create policy "Admins can read members"
  on public.members
  for select
  to authenticated
  using (public.is_admin());

create policy "Admins can insert members"
  on public.members
  for insert
  to authenticated
  with check (public.is_admin());

create policy "Admins can update members"
  on public.members
  for update
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "Admins can delete members"
  on public.members
  for delete
  to authenticated
  using (public.is_admin());

-- ============================================================================
-- NEXT STEP (replace with your real admin email(s) before running):
-- insert into public.admins (email, full_name)
-- values ('admin@churchofchrist-kn.com', 'Church Admin')
-- on conflict (email) do nothing;
--
-- Also in Supabase Dashboard -> Authentication -> Sign In / Providers -> Email:
-- Disable "Allow new users to sign up" so only admins you create can log in.
-- ============================================================================
