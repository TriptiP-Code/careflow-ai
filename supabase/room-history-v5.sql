-- Run this AFTER room-lifecycle-v4.sql.
create or replace function public.get_my_care_rooms()
returns table(room_id uuid,patient_name text,doctor_name text,caregiver_name text,relation text,created_at timestamptz,status text,closed_at timestamptz)
language sql security definer set search_path=public as $$
  select r.id,p.full_name,d.full_name,coalesce(c.full_name,'No caregiver added'),coalesce(rc.relation,'Not added'),r.created_at,r.status,r.closed_at
  from care_rooms r join profiles p on p.id=r.patient_id join profiles d on d.id=r.doctor_id
  left join room_caregivers rc on rc.room_id=r.id left join profiles c on c.id=rc.caregiver_id
  where r.patient_id=auth.uid() or r.doctor_id=auth.uid() or rc.caregiver_id=auth.uid()
  order by case r.status when 'Active' then 0 else 1 end, r.created_at desc;
$$;
grant execute on function public.get_my_care_rooms() to authenticated;
