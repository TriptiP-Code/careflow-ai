-- Run this AFTER dashboard-v3.sql.
alter table public.care_rooms add column if not exists status text not null default 'Active' check (status in ('Active','Closed'));
alter table public.care_rooms add column if not exists closed_at timestamptz;
alter table public.care_rooms add column if not exists closed_by uuid references public.profiles(id);

create table if not exists public.medication_logs (
  id uuid primary key default gen_random_uuid(),
  prescription_id uuid not null references public.prescriptions(id) on delete cascade,
  patient_id uuid not null references public.profiles(id),
  taken_on date not null default current_date,
  taken_at timestamptz not null default now(),
  unique(prescription_id, patient_id, taken_on)
);
alter table public.medication_logs enable row level security;

create or replace function public.close_care_room(selected_room uuid)
returns void language plpgsql security definer set search_path=public as $$
begin
  update care_rooms set status='Closed',closed_at=now(),closed_by=auth.uid()
  where id=selected_room and doctor_id=auth.uid() and status='Active';
  if not found then raise exception 'Only the assigned doctor can close an active care room'; end if;
end; $$;

create or replace function public.mark_medicine_taken(selected_prescription uuid)
returns void language plpgsql security definer set search_path=public as $$
begin
  if not exists(select 1 from prescriptions p join consultations c on c.id=p.consultation_id join care_rooms r on r.id=c.room_id where p.id=selected_prescription and r.patient_id=auth.uid() and r.status='Active') then raise exception 'Only the patient in an active room can mark this medicine taken'; end if;
  insert into medication_logs(prescription_id,patient_id) values(selected_prescription,auth.uid()) on conflict(prescription_id,patient_id,taken_on) do nothing;
end; $$;

create or replace function public.get_room_care_plan(selected_room uuid)
returns table(consultation_id uuid,diagnosis text,summary text,precautions text,follow_up_at timestamptz,doctor_name text,created_at timestamptz,medicines jsonb)
language sql security definer set search_path=public as $$
  select c.id,c.diagnosis,c.summary,c.precautions,c.follow_up_at,d.full_name,c.created_at,
    coalesce(jsonb_agg(jsonb_build_object('id',p.id,'name',p.medicine_name,'dose',p.dosage,'instructions',p.instructions,'time',p.medicine_time,'taken_today',exists(select 1 from medication_logs ml where ml.prescription_id=p.id and ml.patient_id=r.patient_id and ml.taken_on=current_date))) filter(where p.id is not null),'[]'::jsonb)
  from consultations c join care_rooms r on r.id=c.room_id join profiles d on d.id=c.doctor_id left join prescriptions p on p.consultation_id=c.id
  where c.room_id=selected_room and (r.patient_id=auth.uid() or r.doctor_id=auth.uid() or exists(select 1 from room_caregivers rc where rc.room_id=r.id and rc.caregiver_id=auth.uid()))
  group by c.id,d.full_name,r.patient_id order by c.created_at desc limit 1;
$$;
grant execute on function public.close_care_room(uuid),public.mark_medicine_taken(uuid),public.get_room_care_plan(uuid) to authenticated;
