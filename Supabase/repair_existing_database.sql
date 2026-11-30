-- ZeroH database repair / migration. Safe to run more than once.
-- Run in Supabase Dashboard > SQL Editor using the project's owner role.
-- Adds columns expected by the current website without deleting existing records.

create extension if not exists pgcrypto;

-- Create tables if this is a fresh project.
create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  name text not null default '',
  mobile text not null default '',
  address text default '',
  area text not null default 'Jhansi City',
  machine text default 'RO Water Purifier',
  products jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);
create table if not exists public.technicians (
  id uuid primary key default gen_random_uuid(),
  name text not null default '',
  mobile text,
  area text,
  created_at timestamptz not null default now()
);
create table if not exists public.service_requests (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid,
  type text not null default 'Service / complaint',
  details text default '',
  assigned_technician text default '',
  status text not null default 'Pending',
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  scheduled_at timestamptz,
  otp_hash text,
  otp_expires_at timestamptz,
  otp_verified_at timestamptz,
  otp_is_admin_override boolean not null default false,
  otp_attempts integer not null default 0
);

-- Repair older tables too: CREATE TABLE IF NOT EXISTS does not add missing columns.
alter table public.customers add column if not exists name text not null default '';
alter table public.customers add column if not exists mobile text not null default '';
alter table public.customers add column if not exists address text default '';
alter table public.customers add column if not exists area text not null default 'Jhansi City';
alter table public.customers add column if not exists machine text default 'RO Water Purifier';
alter table public.customers add column if not exists products jsonb not null default '[]'::jsonb;
alter table public.customers add column if not exists created_at timestamptz not null default now();

alter table public.technicians add column if not exists name text not null default '';
alter table public.technicians add column if not exists mobile text;
alter table public.technicians add column if not exists area text;
alter table public.technicians add column if not exists created_at timestamptz not null default now();

alter table public.service_requests add column if not exists customer_id uuid;
alter table public.service_requests add column if not exists type text not null default 'Service / complaint';
alter table public.service_requests add column if not exists details text default '';
alter table public.service_requests add column if not exists assigned_technician text default '';
alter table public.service_requests add column if not exists status text not null default 'Pending';
alter table public.service_requests add column if not exists created_at timestamptz not null default now();
alter table public.service_requests add column if not exists completed_at timestamptz;
alter table public.service_requests add column if not exists scheduled_at timestamptz;
alter table public.service_requests add column if not exists otp_hash text;
alter table public.service_requests add column if not exists otp_expires_at timestamptz;
alter table public.service_requests add column if not exists otp_verified_at timestamptz;
alter table public.service_requests add column if not exists otp_is_admin_override boolean not null default false;
alter table public.service_requests add column if not exists otp_attempts integer not null default 0;

create index if not exists customers_mobile_idx on public.customers(mobile);
create index if not exists customers_area_idx on public.customers(area);
create index if not exists service_requests_customer_idx on public.service_requests(customer_id);
create index if not exists service_requests_status_idx on public.service_requests(status);

-- Refresh Supabase/PostgREST's cached table definitions.
notify pgrst, 'reload schema';
