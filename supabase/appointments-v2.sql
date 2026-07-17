-- Run this once AFTER appointments.sql.
-- This changes the flow: a care room is created only when a doctor accepts a request.
alter table public.consultation_requests add column if not exists caregiver_id uuid references public.profiles(id) on delete set null;
alter table public.consultation_requests add column if not exists caregiver_relation text check (caregiver_relation in ('Son','Daughter','Son in law','Daughter in law','Husband','Wife'));
alter table public.consultation_requests add column if not exists booking_date date;

drop function if exists public.create_consultation_request(uuid,text,text,uuid,text);
create or replace function public.create_consultation_request(selected_doctor uuid, appointment_type text, problem_description text, selected_caregiver uuid default null, selected_relation text default null)
returns uuid language plpgsql security definer set search_path=public as $$
declare request_id uuid;
begin
  if not exists(select 1 from profiles where id=auth.uid() and role='Patient') then raise exception 'Only patients can request consultations'; end if;
  if not exists(select 1 from profiles where id=selected_doctor and role='Doctor') then raise exception 'Doctor not found'; end if;
  if appointment_type not in ('Emergency','Urgent','Check-up') then raise exception 'Invalid request type'; end if;
  if length(trim(problem_description)) < 5 then raise exception 'Please provide a short description of the problem'; end if;
  if selected_caregiver is not null and not exists(select 1 from profiles where id=selected_caregiver and role='Caregiver') then raise exception 'Caregiver not found'; end if;
  if selected_caregiver is not null and selected_relation is null then raise exception 'Choose the caregiver relationship'; end if;
  insert into consultation_requests(patient_id,doctor_id,request_type,problem_description,caregiver_id,caregiver_relation)
  values(auth.uid(),selected_doctor,appointment_type,trim(problem_description),selected_caregiver,selected_relation) returning id into request_id;
  return request_id;
end; $$;

drop function if exists public.get_my_consultation_requests();

create function public.get_my_consultation_requests()
returns table(
    request_id uuid,
    patient_name text,
    doctor_name text,
    request_type text,
    problem_description text,
    status text,
    requested_at timestamptz,
    booking_date date
)
language sql
security definer
set search_path=public
as $$
select
    cr.id,
    p.full_name,
    d.full_name,
    cr.request_type,
    cr.problem_description,
    cr.status,
    cr.requested_at,
    cr.booking_date
from consultation_requests cr
join profiles p on p.id=cr.patient_id
join profiles d on d.id=cr.doctor_id
where cr.patient_id=auth.uid()
   or cr.doctor_id=auth.uid()
order by
    case cr.status when 'Pending' then 0 else 1 end,
    cr.requested_at desc;
$$;

create or replace function public.get_my_care_rooms()
returns table(room_id uuid,patient_name text,doctor_name text,caregiver_name text,relation text,created_at timestamptz)
language sql security definer set search_path=public as $$
  select r.id,p.full_name,d.full_name,coalesce(c.full_name,'No caregiver added'),coalesce(rc.relation,'Not added'),r.created_at
  from care_rooms r join profiles p on p.id=r.patient_id join profiles d on d.id=r.doctor_id
  left join room_caregivers rc on rc.room_id=r.id left join profiles c on c.id=rc.caregiver_id
  where r.patient_id=auth.uid() or r.doctor_id=auth.uid() or rc.caregiver_id=auth.uid()
  order by r.created_at desc;
$$;

drop function if exists public.respond_to_consultation_request(uuid,text);
create or replace function public.respond_to_consultation_request(selected_request uuid, decision text, selected_booking_date date default null)
returns void language plpgsql security definer set search_path=public as $$
declare patient uuid; doctor uuid; caregiver uuid; relation text; room uuid;
begin
  if decision not in ('Accepted','Denied') then raise exception 'Invalid decision'; end if;
  if decision='Accepted' and selected_booking_date is null then raise exception 'Choose an appointment date'; end if;
  select patient_id,doctor_id,caregiver_id,caregiver_relation into patient,doctor,caregiver,relation from consultation_requests where id=selected_request and doctor_id=auth.uid() and status='Pending';
  if not found then raise exception 'Request not found or already handled'; end if;
  update consultation_requests set status=decision,booking_date=case when decision='Accepted' then selected_booking_date else null end,responded_at=now() where id=selected_request;
  if decision='Accepted' then
    insert into care_rooms(patient_id,doctor_id) values(patient,doctor) on conflict(patient_id,doctor_id) do update set doctor_id=excluded.doctor_id returning id into room;
    if caregiver is not null then insert into room_caregivers(room_id,caregiver_id,relation) values(room,caregiver,relation) on conflict(room_id,caregiver_id) do update set relation=excluded.relation; end if;
  end if;
end; $$;

grant execute on function public.create_consultation_request(uuid,text,text,uuid,text),public.get_my_consultation_requests(),public.respond_to_consultation_request(uuid,text,date) to authenticated;
