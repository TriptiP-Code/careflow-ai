import { supabase } from './supabase';

export type DbProfile = { id: string; full_name: string; email: string; role: 'Doctor'|'Patient'|'Caregiver'; profile_code: string; hospital_name?: string; clinic_address?: string; specialty?: string };
export type Doctor = { id: string; full_name: string; profile_code: string; hospital_name?: string; specialty?: string };
export type RoomData = { room_id: string; patient_name: string; doctor_name: string; caregiver_name: string; relation: string; created_at: string; status?:'Active'|'Closed'; closed_at?:string|null };
export type CarePlan = { consultation_id:string; diagnosis:string; summary?:string; precautions?:string; follow_up_at?:string|null; doctor_name:string; created_at:string; medicines:{id:string;name:string;dose?:string;instructions?:string;time?:string;taken_today?:boolean}[] };
export type ConsultationRequest = { request_id:string; patient_name:string; doctor_name:string; request_type:'Emergency'|'Urgent'|'Check-up'; problem_description:string; status:'Pending'|'Accepted'|'Denied'; requested_at:string; booking_date?:string|null; booking_time?:string|null };
export type DoctorDashboard = { patients_today:number; consultations_this_week:number; consultations_last_week:number; next_patient_name?:string|null; next_request_type?:string|null; next_booking_date?:string|null; next_booking_time?:string|null; schedule:{request_id:string;patient_name:string;request_type:string;booking_date:string;booking_time:string}[] };
export type DoctorPatient = {patient_id:string;patient_name:string;last_consultation_at:string;latest_diagnosis?:string};

const client = () => { if (!supabase) throw new Error('Supabase is not configured. Add VITE_SUPABASE_URL and VITE_SUPABASE_PUBLISHABLE_KEY to .env.local.'); return supabase; };

export async function register(input: {role: DbProfile['role']; name:string; email:string; password:string; hospital?:string; address?:string; specialty?:string}) {
  const { data, error } = await client().auth.signUp({ email: input.email, password: input.password, options: { data: { full_name: input.name, role: input.role, hospital_name: input.hospital || null, clinic_address: input.address || null, specialty: input.specialty || null } } });
  if (error) throw error;
  if (!data.user) throw new Error('Could not create your account.');
  return getMyProfile();
}
export async function login(email:string,password:string) { const {error}=await client().auth.signInWithPassword({email,password}); if(error) throw error; return getMyProfile(); }
export async function getMyProfile() { const {data:{user}}=await client().auth.getUser(); if(!user) return null; const {data,error}=await client().from('profiles').select('*').eq('id',user.id).single(); if(error) throw error; return data as DbProfile; }
export async function searchDoctors(search='') { const {data,error}=await client().rpc('search_doctors',{search_text:search}); if(error) throw error; return (data || []) as Doctor[]; }
export async function lookupCaregiver(code:string) { const {data,error}=await client().rpc('lookup_profile_by_code',{lookup_code:code,required_role:'Caregiver'}); if(error) throw error; return (data?.[0] || null) as {id:string;full_name:string;profile_code:string}|null; }
export async function createCareRoom(doctorId:string, caregiverId:string, relation:string) { const {data,error}=await client().rpc('create_care_room',{selected_doctor:doctorId,selected_caregiver:caregiverId,caregiver_relation:relation}); if(error) throw error; return data as string; }
export async function addCaregiverToRoom(roomId:string, caregiverId:string, relation:string) { const {error}=await client().rpc('add_caregiver_to_room',{selected_room:roomId,selected_caregiver:caregiverId,caregiver_relation:relation}); if(error) throw error; }
export async function createPrescription(roomId:string, diagnosis:string, summary:string, precautions:string, followUp:string, transcript:string, medicines:{name:string;dose:string;instructions:string;time:string}[]) { const {error}=await client().rpc('create_consultation_with_prescription',{selected_room:roomId,diagnosis_text:diagnosis,summary_text:summary,precautions_text:precautions,follow_up_date:followUp || null,transcript_text:transcript || null,medicines}); if(error) throw error; }
export async function getRoomCarePlan(roomId:string) { const {data,error}=await client().rpc('get_room_care_plan',{selected_room:roomId}); if(error) throw error; return (data?.[0] || null) as CarePlan|null; }
export async function markMedicineTaken(prescriptionId:string) { const {error}=await client().rpc('mark_medicine_taken',{selected_prescription:prescriptionId}); if(error) throw error; }
export async function closeCareRoom(roomId:string) { const {error}=await client().rpc('close_care_room',{selected_room:roomId}); if(error) throw error; }
export async function createConsultationRequest(doctorId:string, requestType:string, description:string, caregiverId?:string, relation?:string) { const {error}=await client().rpc('create_consultation_request',{selected_doctor:doctorId,appointment_type:requestType,problem_description:description,selected_caregiver:caregiverId || null,selected_relation:relation || null}); if(error) throw error; }
export async function getMyConsultationRequests() { const {data,error}=await client().rpc('get_my_consultation_requests'); if(error) throw error; return (data || []) as ConsultationRequest[]; }
export async function respondToConsultationRequest(requestId:string, decision:'Accepted'|'Denied', bookingDate?:string, bookingTime?:string) { const {error}=await client().rpc('respond_to_consultation_request',{selected_request:requestId,decision,selected_booking_date:bookingDate || null,selected_booking_time:bookingTime || null}); if(error) throw error; }
export async function getDoctorDashboard() { const {data,error}=await client().rpc('get_doctor_dashboard'); if(error) throw error; return (data?.[0] || null) as DoctorDashboard|null; }
export async function getDoctorPatients() { const {data,error}=await client().rpc('get_doctor_patients'); if(error) throw error; return (data || []) as DoctorPatient[]; }
export async function getMyRoom() { const {data,error}=await client().rpc('get_my_care_rooms'); if(error) throw error; return (data?.[0] || null) as RoomData|null; }
export async function getMyRooms() { const {data,error}=await client().rpc('get_my_care_rooms'); if(error) throw error; return (data || []) as RoomData[]; }
