# 🩺 CareFlow AI

CareFlow AI is a full-stack healthcare coordination platform designed to connect **Doctors**, **Patients**, and **Caregivers** through a secure shared **Care Room**.

The platform streamlines consultation management, prescription sharing, medication tracking, and follow-up care while ensuring that the **doctor remains the primary decision-maker**. AI is used to organize and communicate healthcare information—not to replace medical professionals.

---

# ✨ Features

## 👨‍⚕️ Doctor

Doctors can:

- Create a professional profile with clinic and specialty details.
- Receive **Emergency**, **Urgent**, and **Check-up** consultation requests.
- Accept or reject consultation requests.
- Schedule appointments for:
  - Today
  - Tomorrow
  - Any specific date and time
- Prevent double-booking of appointment slots.
- View a real-time dashboard including:
  - Patients today
  - Weekly consultations
  - Next appointment
  - Today's schedule
  - Recent patients
- Start consultations inside a secure shared Care Room.
- Use browser voice transcription during consultations.
- Create structured prescriptions including:
  - Diagnosis
  - Medicines
  - Dosage
  - Timing
  - Precautions
  - Follow-up date
- Close Care Rooms while preserving complete patient history.

---

## 🧑‍🤝‍🧑 Patient

Patients can:

- Register and manage their account.
- Search and request consultations with registered doctors.
- Choose consultation priority:
  - Emergency
  - Urgent
  - Check-up
- Describe their health concerns.
- Add caregivers using their unique CareFlow ID.
- Have multiple Care Rooms with different doctors.
- View:
  - Prescriptions
  - Medicine schedules
  - Precautions
  - Follow-up dates
- Mark medicines as **Taken**.
- View a complete health journey including consultations and follow-ups.
- Access both active and closed Care Rooms.

---

## 👨‍👩‍👧 Caregiver

Caregivers can:

- Register and receive a unique CareFlow ID.
- Share their ID with patients.
- View consultation information with patient consent.
- Access:
  - Prescriptions
  - Medicine schedules
  - Precautions
  - Follow-up details
- Track whether medicines have been marked as **Taken**.
- View active and closed Care Room history.

---

# 🤖 AI Assistance

CareFlow AI enhances healthcare communication by organizing doctor-approved information.

## 1. Voice Consultation Support

Doctors can use browser voice transcription during consultations.

The transcript helps capture consultation details, allowing doctors to review and finalize structured prescriptions.

---

## 2. Structured Prescription Creation

Each consultation is transformed into a clear care plan containing:

- Diagnosis
- Doctor's summary
- Medicine name
- Dosage
- Timing
- Instructions
- Precautions
- Follow-up date

This improves clarity for both patients and caregivers.

---

## 3. Medicine Scheduling

Patients receive detailed medicine instructions such as:

**Example**

- Medicine: Paracetamol 500 mg
- Dose: 1 tablet
- Timing: After breakfast
- Duration: 5 days

Patients can mark medicines as **Taken**, and caregivers can monitor adherence.

---

## 4. Consultation Prioritization

Patients classify consultation requests as:

- 🚨 Emergency
- ⚠️ Urgent
- 📅 Check-up

This helps doctors prioritize appointments efficiently.

---

## 5. Shared Care Context

All authorized users access the same treatment information through a shared Care Room.

```text
Doctor
   │
   ▼
Shared Care Room
   ├── Patient
   └── Caregiver(s)
```

This minimizes misunderstandings, missed medications, and forgotten follow-ups.

---

## 6. Care Timeline

CareFlow AI organizes:

- Consultations
- Prescriptions
- Follow-ups
- Care Room history

into a single, easy-to-understand health journey.

---

# ⚠️ Important Safety Principle

CareFlow AI **does not diagnose patients** and **does not replace healthcare professionals**.

The doctor remains solely responsible for:

- Diagnosis
- Prescriptions
- Medical advice
- Follow-up decisions

AI is used only to:

- Capture consultation information
- Organize healthcare data
- Structure prescriptions
- Improve communication among authorized participants

---

# 🛠 Technology Stack

| Layer | Technology |
|--------|------------|
| Frontend | React + Vite + TypeScript |
| Styling | Custom CSS |
| Icons | Lucide React |
| Authentication | Supabase Auth |
| Database | Supabase PostgreSQL |
| Voice Transcription | Browser Web Speech API |
| Hosting | Vercel |
| Database Security | Supabase Row Level Security (RLS) |

---

# 🗄 Database Structure

| Table | Purpose |
|--------|---------|
| profiles | Doctor, patient, and caregiver profile data |
| consultation_requests | Appointment requests and doctor decisions |
| care_rooms | Shared doctor-patient Care Rooms |
| room_caregivers | Caregivers connected to Care Rooms |
| consultations | Consultation records |
| prescriptions | Medicine and prescription details |
| medication_logs | Medicine taken status |
| diagnostic_reports | Report metadata and future uploads |

---

# 🚀 Local Setup

Install dependencies:

```bash
npm install
```

Start the development server:

```bash
npm run dev
```

---

## Environment Variables

Create a `.env.local` file:

```env
VITE_SUPABASE_URL=your-supabase-project-url
VITE_SUPABASE_PUBLISHABLE_KEY=your-supabase-publishable-key
```

---

# 🗃 Supabase Setup

Run the SQL migrations in the following order:

```text
supabase/schema.sql

supabase/appointments.sql

supabase/appointments-v2.sql

supabase/prescriptions-v2.sql

supabase/dashboard-v3.sql

supabase/room-lifecycle-v4.sql

supabase/room-history-v5.sql
```

---

# 🌐 Deployment

The application can be deployed for free using **Vercel**.

Build the project:

```bash
npm run build
```

Add the same environment variables in:

```
Vercel Project Settings
→ Environment Variables
```

---

# 🚀 Future Improvements

- Gemini-powered consultation summarization via secure backend functions
- Diagnostic report uploads using Supabase Storage
- Medicine reminder notifications
- Follow-up reminders
- Calendar integrations
- Real-time Care Room synchronization
- Google Sign-In
- Downloadable prescription PDFs
- Audit logs
- Enhanced consent management

---

# 📌 Project Vision

CareFlow AI aims to make healthcare communication simple, transparent, and collaborative by connecting doctors, patients, and caregivers within a secure shared ecosystem. By combining structured healthcare workflows with responsible AI assistance, the platform improves treatment coordination while ensuring that all medical decisions remain under the doctor's control.