-- Run this once AFTER schema.sql, appointments.sql, and appointments-v2.sql.
alter table public.consultations add column if not exists precautions text;
alter table public.consultations add column if not exists transcript text;
alter table public.prescriptions add column if not exists medicine_time text;

create or replace function public.create_consultation_with_prescription(selected_room uuid, diagnosis_text text, summary_text text, precautions_text text, follow_up_date date default null, transcript_text text default null, medicines jsonb default '[]'::jsonb)
returns uuid language plpgsql security definer set search_path=public as $$
declare consultation_id uuid; patient uuid;
begin
  select patient_id into patient from care_rooms where id=selected_room and doctor_id=auth.uid();
  if not found then raise exception 'Only the doctor assigned to this room can create a consultation'; end if;
  if length(trim(diagnosis_text)) < 2 then raise exception 'Diagnosis is required'; end if;
  insert into consultations(room_id,doctor_id,patient_id,diagnosis,summary,precautions,follow_up_at,transcript)
  values(selected_room,auth.uid(),patient,trim(diagnosis_text),nullif(trim(summary_text),''),nullif(trim(precautions_text),''),follow_up_date,nullif(trim(transcript_text),'')) returning id into consultation_id;
  insert into prescriptions(consultation_id,medicine_name,dosage,instructions,medicine_time)
  select consultation_id, item->>'name', item->>'dose', item->>'instructions', item->>'time'
  from jsonb_array_elements(medicines) item
  where coalesce(trim(item->>'name'),'') <> '';
  return consultation_id;
end; $$;

create or replace function public.get_room_care_plan(selected_room uuid)
returns table(consultation_id uuid,diagnosis text,summary text,precautions text,follow_up_at timestamptz,doctor_name text,created_at timestamptz,medicines jsonb)
language sql security definer set search_path=public as $$
  select c.id,c.diagnosis,c.summary,c.precautions,c.follow_up_at,d.full_name,c.created_at,
    coalesce(jsonb_agg(jsonb_build_object('name',p.medicine_name,'dose',p.dosage,'instructions',p.instructions,'time',p.medicine_time)) filter(where p.id is not null),'[]'::jsonb)
  from consultations c join care_rooms r on r.id=c.room_id join profiles d on d.id=c.doctor_id left join prescriptions p on p.consultation_id=c.id
  where c.room_id=selected_room and (r.patient_id=auth.uid() or r.doctor_id=auth.uid() or exists(select 1 from room_caregivers rc where rc.room_id=r.id and rc.caregiver_id=auth.uid()))
  group by c.id,d.full_name order by c.created_at desc limit 1;
$$;
grant execute on function public.create_consultation_with_prescription(uuid,text,text,text,date,text,jsonb),public.get_room_care_plan(uuid) to authenticated;
