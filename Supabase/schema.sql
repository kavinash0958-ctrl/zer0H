-- ZeroH service management schema + OTP workflow.
create extension if not exists pgcrypto;

create table if not exists public.customers (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 mobile text not null,
 address text default '',
 area text not null default 'Jhansi City',
 machine text default 'RO Water Purifier',
 created_at timestamptz not null default now()
);
alter table public.customers add column if not exists products jsonb not null default '[]'::jsonb;

create index if not exists customers_mobile_idx on public.customers(mobile);
create index if not exists customers_area_idx on public.customers(area);

create table if not exists public.technicians (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 mobile text,
 area text,
 created_at timestamptz not null default now()
);

create table if not exists public.service_requests (
 id uuid primary key default gen_random_uuid(),
 customer_id uuid not null references public.customers(id) on delete cascade,
 type text not null check (type in ('Installation','Service / complaint')),
 details text default '',
 assigned_technician text default '',
 status text not null default 'Pending' check (status in ('Pending','In progress','Completed')),
 created_at timestamptz not null default now(),
 completed_at timestamptz,
 scheduled_at timestamptz,
 otp_hash text,
 otp_expires_at timestamptz,
 otp_verified_at timestamptz,
 otp_is_admin_override boolean not null default false,
 otp_attempts integer not null default 0
);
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

-- Normalize the corrected area spelling in existing records.
update public.customers set area='ORAI' where upper(area)='URAI';
update public.technicians set area='ORAI' where upper(area)='URAI';

alter table public.customers enable row level security;
alter table public.technicians enable row level security;
alter table public.service_requests enable row level security;

drop policy if exists "Authenticated staff can manage customers" on public.customers;
create policy "Authenticated staff can manage customers" on public.customers for all to authenticated using (true) with check (true);
drop policy if exists "Authenticated staff can manage technicians" on public.technicians;
create policy "Authenticated staff can manage technicians" on public.technicians for all to authenticated using (true) with check (true);
drop policy if exists "Authenticated staff can manage service requests" on public.service_requests;
create policy "Authenticated staff can manage service requests" on public.service_requests for all to authenticated using (true) with check (true);

-- A case cannot be marked Completed by a direct table update. Only OTP verification can do it.
create or replace function public.prevent_unverified_completion()
returns trigger language plpgsql set search_path = public as $$
begin
 if new.status = 'Completed' and (old.otp_verified_at is not null or new.otp_verified_at is null or new.otp_hash is not null) then
   raise exception 'Customer OTP verification is required before completing this case';
 end if;
 return new;
end; $$;
drop trigger if exists service_request_completion_guard on public.service_requests;
create trigger service_request_completion_guard before update of status on public.service_requests
for each row execute function public.prevent_unverified_completion();

-- Creates a 6-digit OTP, stores only its SHA-256 hash, and returns the code once to authenticated staff.
-- Admin override uses the same verification gate, but is generated from the separate Admin OTP action.
create or replace function public.issue_service_otp(p_request_id uuid, p_admin_override boolean default false)
returns text language plpgsql security definer set search_path = public, extensions as $$
declare v_otp text; v_bytes bytea;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if not exists(select 1 from public.service_requests where id=p_request_id and status <> 'Completed') then
   raise exception 'Request not found or already completed';
 end if;
 v_bytes := gen_random_bytes(4);
 v_otp := lpad(((get_byte(v_bytes,0)::bigint * 16777216 + get_byte(v_bytes,1)::bigint * 65536 + get_byte(v_bytes,2)::bigint * 256 + get_byte(v_bytes,3)::bigint) % 1000000)::text,6,'0');
 update public.service_requests
 set otp_hash=encode(digest(v_otp,'sha256'),'hex'),
     otp_expires_at=now()+interval '30 minutes',
     otp_verified_at=null,
     otp_is_admin_override=coalesce(p_admin_override,false),
     otp_attempts=0,
     status='In progress',
     completed_at=null
 where id=p_request_id;
 return v_otp;
end; $$;

create or replace function public.verify_service_otp(p_request_id uuid, p_otp text)
returns boolean language plpgsql security definer set search_path = public, extensions as $$
declare v_row public.service_requests%rowtype;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select * into v_row from public.service_requests where id=p_request_id for update;
 if not found then raise exception 'Request not found'; end if;
 if v_row.status='Completed' then raise exception 'Case is already completed'; end if;
 if v_row.otp_hash is null or v_row.otp_expires_at is null or v_row.otp_expires_at < now() then
   return false;
 end if;
 if v_row.otp_attempts >= 5 then return false; end if;
 if v_row.otp_hash <> encode(digest(coalesce(p_otp,''),'sha256'),'hex') then
   update public.service_requests set otp_attempts=otp_attempts+1 where id=p_request_id;
   return false;
 end if;
 update public.service_requests
 set status='Completed', completed_at=now(), otp_verified_at=now(),
     otp_hash=null, otp_expires_at=null
 where id=p_request_id;
 return true;
end; $$;

revoke all on function public.issue_service_otp(uuid,boolean) from public;
revoke all on function public.verify_service_otp(uuid,text) from public;
grant execute on function public.issue_service_otp(uuid,boolean) to authenticated;
grant execute on function public.verify_service_otp(uuid,text) to authenticated;
