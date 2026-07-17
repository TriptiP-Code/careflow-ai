-- Run this once in Supabase Dashboard → SQL Editor, after schema.sql.
create table if not exists public.consultation_requests (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles(id) on delete cascade,
  doctor_id uuid not null references public.profiles(id) on delete cascade,
  request_type text not null check (request_type in ('Emergency','Urgent','Check-up')),
  problem_description text not null,
  status text not null default 'Pending' check (status in ('Pending','Accepted','Denied')),
  requested_at timestamptz not null default now(),
  responded_at timestamptz
);
alter table public.consultation_requests enable row level security;

create or replace function public.create_consultation_request(selected_doctor uuid, appointment_type text, problem_description text)
returns uuid language plpgsql security definer set search_path=public as $$
declare request_id uuid;
begin
  if not exists(select 1 from profiles where id=auth.uid() and role='Patient') then
    raise exception 'Only patients can request consultations';
  end if;
  if not exists(select 1 from profiles where id=selected_doctor and role='Doctor') then
    raise exception 'Doctor not found';
  end if;
  if appointment_type not in ('Emergency','Urgent','Check-up') then
    raise exception 'Invalid request type';
  end if;
  if length(trim(problem_description)) < 5 then
    raise exception 'Please provide a short description of the problem';
  end if;
  insert into consultation_requests(patient_id,doctor_id,request_type,problem_description)
  values(auth.uid(),selected_doctor,appointment_type,trim(problem_description)) returning id into request_id;
  return request_id;
end; $$;

create or replace function public.get_my_consultation_requests()
returns table(request_id uuid,patient_name text,doctor_name text,request_type text,problem_description text,status text,requested_at timestamptz)
language sql security definer set search_path=public as $$
  select cr.id,p.full_name,d.full_name,cr.request_type,cr.problem_description,cr.status,cr.requested_at
  from consultation_requests cr
  join profiles p on p.id=cr.patient_id
  join profiles d on d.id=cr.doctor_id
  where cr.patient_id=auth.uid() or cr.doctor_id=auth.uid()
  order by case cr.status when 'Pending' then 0 else 1 end, cr.requested_at desc;
$$;

create or replace function public.respond_to_consultation_request(selected_request uuid, decision text)
returns void language plpgsql security definer set search_path=public as $$
begin
  if decision not in ('Accepted','Denied') then raise exception 'Invalid decision'; end if;
  update consultation_requests set status=decision,responded_at=now()
  where id=selected_request and doctor_id=auth.uid() and status='Pending';
  if not found then raise exception 'Request not found or already handled'; end if;
end; $$;

grant execute on function public.create_consultation_request(uuid,text,text),public.get_my_consultation_requests(),public.respond_to_consultation_request(uuid,text) to authenticated;
