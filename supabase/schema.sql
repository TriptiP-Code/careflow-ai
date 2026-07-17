-- Run this once in Supabase Dashboard → SQL Editor.
create extension if not exists pgcrypto;

create type public.user_role as enum ('Doctor','Patient','Caregiver');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text not null,
  role public.user_role not null,
  profile_code text not null unique default ('CF-' || upper(substr(encode(gen_random_bytes(6),'hex'),1,8))),
  hospital_name text,
  clinic_address text,
  specialty text,
  created_at timestamptz not null default now()
);

create table public.care_rooms (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles(id),
  doctor_id uuid not null references public.profiles(id),
  created_at timestamptz not null default now(),
  unique(patient_id, doctor_id)
);
create table public.room_caregivers (
  room_id uuid not null references public.care_rooms(id) on delete cascade,
  caregiver_id uuid not null references public.profiles(id),
  relation text not null check (relation in ('Son','Daughter','Son in law','Daughter in law','Husband','Wife')),
  created_at timestamptz not null default now(),
  primary key(room_id, caregiver_id)
);
create table public.consultations (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.care_rooms(id) on delete cascade,
  doctor_id uuid not null references public.profiles(id),
  patient_id uuid not null references public.profiles(id),
  summary text,
  diagnosis text,
  follow_up_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.prescriptions (
  id uuid primary key default gen_random_uuid(),
  consultation_id uuid not null references public.consultations(id) on delete cascade,
  medicine_name text not null, dosage text, instructions text, start_date date, end_date date
);
create table public.diagnostic_reports (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.care_rooms(id) on delete cascade,
  report_name text not null, storage_path text, status text default 'Pending', created_at timestamptz not null default now()
);

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.profiles (id,full_name,email,role,hospital_name,clinic_address,specialty)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name','CareFlow user'), new.email, (new.raw_user_meta_data->>'role')::public.user_role, new.raw_user_meta_data->>'hospital_name', new.raw_user_meta_data->>'clinic_address', new.raw_user_meta_data->>'specialty');
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security; alter table public.care_rooms enable row level security; alter table public.room_caregivers enable row level security; alter table public.consultations enable row level security; alter table public.prescriptions enable row level security; alter table public.diagnostic_reports enable row level security;
create policy "read own profile" on public.profiles for select to authenticated using ((select auth.uid())=id);
create policy "update own profile" on public.profiles for update to authenticated using ((select auth.uid())=id) with check ((select auth.uid())=id);

create or replace function public.search_doctors(search_text text default '') returns table(id uuid,full_name text,profile_code text,hospital_name text,specialty text) language sql security definer set search_path=public as $$ select id,full_name,profile_code,hospital_name,specialty from profiles where role='Doctor' and (search_text='' or full_name ilike '%'||search_text||'%' or specialty ilike '%'||search_text||'%' or hospital_name ilike '%'||search_text||'%') order by full_name; $$;
create or replace function public.lookup_profile_by_code(lookup_code text,required_role public.user_role) returns table(id uuid,full_name text,profile_code text) language sql security definer set search_path=public as $$ select id,full_name,profile_code from profiles where upper(profile_code)=upper(lookup_code) and role=required_role limit 1; $$;
create or replace function public.create_care_room(selected_doctor uuid,selected_caregiver uuid,caregiver_relation text) returns uuid language plpgsql security definer set search_path=public as $$ declare room uuid; begin
 if not exists(select 1 from profiles where id=auth.uid() and role='Patient') then raise exception 'Only patients can create care rooms'; end if;
 if not exists(select 1 from profiles where id=selected_doctor and role='Doctor') then raise exception 'Doctor not found'; end if;
 if not exists(select 1 from profiles where id=selected_caregiver and role='Caregiver') then raise exception 'Caregiver not found'; end if;
 insert into care_rooms(patient_id,doctor_id) values(auth.uid(),selected_doctor) on conflict(patient_id,doctor_id) do update set doctor_id=excluded.doctor_id returning id into room;
 insert into room_caregivers(room_id,caregiver_id,relation) values(room,selected_caregiver,caregiver_relation) on conflict(room_id,caregiver_id) do update set relation=excluded.relation; return room; end; $$;
create or replace function public.get_my_care_rooms() returns table(room_id uuid,patient_name text,doctor_name text,caregiver_name text,relation text,created_at timestamptz) language sql security definer set search_path=public as $$ select r.id,p.full_name,d.full_name,c.full_name,rc.relation,r.created_at from care_rooms r join profiles p on p.id=r.patient_id join profiles d on d.id=r.doctor_id join room_caregivers rc on rc.room_id=r.id join profiles c on c.id=rc.caregiver_id where r.patient_id=auth.uid() or r.doctor_id=auth.uid() or rc.caregiver_id=auth.uid() order by r.created_at desc; $$;
create or replace function public.add_caregiver_to_room(selected_room uuid,selected_caregiver uuid,caregiver_relation text) returns void language plpgsql security definer set search_path=public as $$ begin if not exists(select 1 from care_rooms where id=selected_room and patient_id=auth.uid()) then raise exception 'Only the patient can add caregivers'; end if; if not exists(select 1 from profiles where id=selected_caregiver and role='Caregiver') then raise exception 'Caregiver not found'; end if; insert into room_caregivers(room_id,caregiver_id,relation) values(selected_room,selected_caregiver,caregiver_relation) on conflict(room_id,caregiver_id) do update set relation=excluded.relation; end; $$;
grant execute on function public.search_doctors(text),public.lookup_profile_by_code(text,public.user_role),public.create_care_room(uuid,uuid,text),public.add_caregiver_to_room(uuid,uuid,text),public.get_my_care_rooms() to authenticated;
