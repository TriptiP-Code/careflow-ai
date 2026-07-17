-- Run this AFTER prescriptions-v2.sql.
-- Adds appointment time, prevents double-booking, and provides doctor dashboard data.
alter table public.consultation_requests add column if not exists booking_time time;
create unique index if not exists consultation_requests_doctor_slot_unique
on public.consultation_requests(doctor_id, booking_date, booking_time)
where status = 'Accepted' and booking_date is not null and booking_time is not null;

drop function if exists public.respond_to_consultation_request(uuid,text,date);
create or replace function public.respond_to_consultation_request(selected_request uuid, decision text, selected_booking_date date default null, selected_booking_time time default null)
returns void language plpgsql security definer set search_path=public as $$
declare patient uuid; doctor uuid; caregiver uuid; relation text; room uuid;
begin
  if decision not in ('Accepted','Denied') then raise exception 'Invalid decision'; end if;
  if decision='Accepted' and (selected_booking_date is null or selected_booking_time is null) then raise exception 'Choose an appointment date and time'; end if;
  select patient_id,doctor_id,caregiver_id,caregiver_relation into patient,doctor,caregiver,relation from consultation_requests where id=selected_request and doctor_id=auth.uid() and status='Pending';
  if not found then raise exception 'Request not found or already handled'; end if;
  if decision='Accepted' and exists(select 1 from consultation_requests where doctor_id=auth.uid() and status='Accepted' and booking_date=selected_booking_date and booking_time=selected_booking_time) then raise exception 'That appointment slot is already booked'; end if;
  update consultation_requests set status=decision,booking_date=case when decision='Accepted' then selected_booking_date else null end,booking_time=case when decision='Accepted' then selected_booking_time else null end,responded_at=now() where id=selected_request;
  if decision='Accepted' then
    insert into care_rooms(patient_id,doctor_id) values(patient,doctor) on conflict(patient_id,doctor_id) do update set doctor_id=excluded.doctor_id returning id into room;
    if caregiver is not null then insert into room_caregivers(room_id,caregiver_id,relation) values(room,caregiver,relation) on conflict(room_id,caregiver_id) do update set relation=excluded.relation; end if;
  end if;
end; $$;

create or replace function public.get_doctor_dashboard()
returns table(patients_today bigint,consultations_this_week bigint,consultations_last_week bigint,next_patient_name text,next_request_type text,next_booking_date date,next_booking_time time,schedule jsonb)
language sql security definer set search_path=public as $$
  with accepted as (select * from consultation_requests where doctor_id=auth.uid() and status='Accepted'), next_slot as (select cr.*,p.full_name from accepted cr join profiles p on p.id=cr.patient_id where (cr.booking_date,cr.booking_time) >= (current_date,localtime) order by cr.booking_date,cr.booking_time limit 1), today_schedule as (select cr.*,p.full_name from accepted cr join profiles p on p.id=cr.patient_id where cr.booking_date=current_date order by cr.booking_time)
  select (select count(*) from accepted where booking_date=current_date),
  (select count(*) from accepted where booking_date >= date_trunc('week',current_date)::date and booking_date < (date_trunc('week',current_date)+interval '1 week')::date),
  (select count(*) from accepted where booking_date >= (date_trunc('week',current_date)-interval '1 week')::date and booking_date < date_trunc('week',current_date)::date),
  (select full_name from next_slot),(select request_type from next_slot),(select booking_date from next_slot),(select booking_time from next_slot),
  coalesce((select jsonb_agg(jsonb_build_object('request_id',id,'patient_name',full_name,'request_type',request_type,'booking_date',booking_date,'booking_time',booking_time) order by booking_time) from today_schedule),'[]'::jsonb);
$$;

create or replace function public.get_doctor_patients()
returns table(patient_id uuid,patient_name text,last_consultation_at timestamptz,latest_diagnosis text)
language sql security definer set search_path=public as $$
  select p.id,p.full_name,max(c.created_at), (array_agg(c.diagnosis order by c.created_at desc))[1]
  from consultations c join profiles p on p.id=c.patient_id where c.doctor_id=auth.uid()
  group by p.id,p.full_name order by max(c.created_at) desc;
$$;
grant execute on function public.respond_to_consultation_request(uuid,text,date,time),public.get_doctor_dashboard(),public.get_doctor_patients() to authenticated;
