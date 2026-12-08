# Sign Up 3 Tahap (OTP-First) & Kunci Nama Teknisi Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengubah alur Sign Up mahasiswa menjadi 3 tahap (Email Kampus -> Verifikasi OTP -> Isi Data Diri & Password) dan mengunci nama teknisi pelaksana di 3 lapis (UI, Repository, PostgreSQL) setelah tahap Ambil Tugas.

**Architecture:** Sign Up menggunakan Edge Function `auth-signup-otp` (cek duplikasi profil + rate limit + `signInWithOtp`), verifikasi `OtpType.email`, lalu langkah 3 memanggil `auth.updateUser(password)` + RPC `public.complete_student_profile(...)`. Kunci nama teknisi ditegakkan pada `guard_report_update()` di PostgreSQL, `FacilityRepository` (`claimReportByTechnician` & `updateReportStatus`), dan `_AdminStatusUpdateSheetBody` di UI.

**Tech Stack:** Flutter 3.x+ (`supabase_flutter`), PostgreSQL + Supabase Auth + Edge Functions (Deno/TypeScript), `flutter_test` + `pgTAP`.

**Spec:** `docs/superpowers/specs/2026-12-08-signup-otp-first-and-tech-name-lock-design.md`

## Global Constraints
- Domain mahasiswa wajib: `@students.universitasmulia.ac.id` (regex ketat `^[a-z0-9._%+-]+@students\.universitasmulia\.ac\.id$`).
- Batas minimal password: `minPasswordLength = 8`, maks 128 karakter.
- Edge Function wajib mengikuti pola keamanan eksisting: CORS allowlist (`ALLOWED_ORIGINS` + localhost + `faridnr.github.io` + native tanpa `Origin`), `POST` only, payload <= 16 KB, `Cache-Control: no-store`, rate limit via `public.auth_login_attempts`.
- Touch target minimal 44dp/48dp, tanpa em dash (`—`) pada teks UI, tanpa dependensi baru.

## Review Focus
- Email yang sudah terdaftar aktif tidak boleh menerima OTP dari tab Sign Up (ditolak `409 already_registered`).
- Akun yang baru verifikasi OTP lalu menutup aplikasi sebelum isi data diri harus bisa mengulang OTP dan menyelesaikan Langkah 3 tanpa terblokir, serta tetap tidak bisa membaca data tabel apa pun sebelum profil lengkap.
- Saat Langkah 3 gagal karena NIM duplikat, percobaan ulang dengan password yang sama harus tetap mulus (error `same_password` ditangani).
- Nama teknisi yang sudah diisi pada tahap `Ambil Tugas` tidak boleh berubah di tahap `Diproses -> Diperbaiki`, `Diperbaiki -> Selesai`, maupun setelah mahasiswa `Reopen`, baik dari UI, Repository, maupun PostgREST langsung.
- Semua 60+ unit/widget test dan `flutter analyze` wajib tetap hijau.

---

### Task 1: Migrasi SQL (OTP-First Onboarding + Kunci `assigned_technician`) & Edge Function `auth-signup-otp`

**Files:**
- Create: `supabase/migrations/20261208000000_signup_otp_first_and_tech_lock.sql`
- Create: `supabase/functions/auth-signup-otp/index.ts`
- Modify: `supabase/tests/rls_test.sql`

**Interfaces:**
- Produces:
  - SQL RPC `public.complete_student_profile(p_name text, p_nim text, p_prodi text, p_phone text) returns void` (granted to `authenticated`).
  - Edge Function `POST /functions/v1/auth-signup-otp` body `{ email: string }` -> `200 { ok: true }` | `400` | `403` | `409 { error: "already_registered", message }` | `429 { error: "rate_limited", message }`.
  - Updated trigger `handle_new_user()` (allows `signInWithOtp` without metadata while still rejecting non-campus emails) & `guard_report_update()` (blocks changing non-empty `assigned_technician` by teknisi).

- [ ] **Step 1:** Tulis migrasi `supabase/migrations/20261208000000_signup_otp_first_and_tech_lock.sql` dan terapkan ke Supabase production via `apply_migration`.
- [ ] **Step 2:** Tulis Edge Function `supabase/functions/auth-signup-otp/index.ts` dan deploy ke Supabase production via `deploy_edge_function` (`verify_jwt: false`).
- [ ] **Step 3:** Perbarui `supabase/tests/rls_test.sql` menambahkan assertion untuk `complete_student_profile()` dan penguncian `assigned_technician` oleh teknisi.
- [ ] **Step 4:** Verifikasi privilege SQL live (`execute_sql`) dan `get_advisors(type: 'security')`.

---

### Task 2: Data Layer & Repository untuk Sign Up 3 Tahap (OTP-First)

**Files:**
- Modify: `lib/data/facility_database.dart`
- Modify: `lib/state/facility_repository.dart`
- Modify: `test/support/fake_facility_database.dart`

**Interfaces:**
- Produces:
  - `FacilityDatabase.requestStudentSignupOtp(String email) -> Future<void>`
  - `FacilityDatabase.verifyStudentSignupEmailOtp({required String email, required String token}) -> Future<bool>` (mengembalikan `true` jika profil sudah ada, `false` jika perlu melengkapi profil di Langkah 3)
  - `FacilityDatabase.completeStudentSignupProfile({required String name, required String nim, required String prodi, required String phone, required String password}) -> Future<String>` (mengembalikan `userId`)
  - `FacilityRepository.isSignupProfilePending`, `pendingSignupEmail`, `requestStudentSignupOtp(email)`, `verifyStudentSignupEmailOtp(email, token)`, `completeStudentSignupProfile(...)`, `cancelStudentSignupProfile()`.

- [ ] **Step 1:** Implementasikan 3 method baru di `FacilityDatabase` + override padanannya di `FakeFacilityDatabase` (pertahankan kompatibilitas `signUpStudent` legacy untuk test negatif bila diperlukan atau migrasikan seluruh test ke alur 3 tahap baru).
- [ ] **Step 2:** Implementasikan state onboarding Langkah 3 dan method terkait di `FacilityRepository`.

---

### Task 3: UI LoginScreen Sign Up 3 Tahap (Email -> OTP -> Lengkapi Data Diri & Password)

**Files:**
- Modify: `lib/screens/login_screen.dart`

**Interfaces:**
- Consumes: `FacilityRepository.requestStudentSignupOtp`, `verifyStudentSignupEmailOtp`, `completeStudentSignupProfile`, `cancelStudentSignupProfile`.
- Produces widget keys:
  - Langkah 1: `signup_email_field`, `signup_submit_button`
  - Langkah 2: `otp_email_field`, `otp_code_field`, `otp_verify_button`, `otp_resend_button`
  - Langkah 3: `signup_name_field`, `signup_nim_field`, `signup_phone_field`, `signup_password_field`, `signup_confirm_password_field`, `complete_profile_submit_button`.

- [ ] **Step 1:** Tambahkan `_AuthViewMode.completeProfile` dan indikator 3 tahap ringkas (`1. Email` -> `2. OTP` -> `3. Data Diri`).
- [ ] **Step 2:** Sederhanakan `_buildSignUpForm()` menjadi Langkah 1 (hanya Email Kampus + tombol `Kirim Kode OTP`).
- [ ] **Step 3:** Perbarui `_handleVerifyOtp()` agar setelah OTP valid berpindah ke `_AuthViewMode.completeProfile` (atau langsung masuk jika akun lama sudah lengkap).
- [ ] **Step 4:** Bangun `_buildCompleteProfileForm()` untuk Langkah 3 (email terverifikasi read-only, Nama Lengkap, NIM, Program Studi, Nomor Telepon, Password min 8 karakter, Konfirmasi Password, tombol `Selesaikan Pendaftaran`, tombol batal).

---

### Task 4: Kunci Nama Teknisi di Repository & UI Modal Perbarui Status

**Files:**
- Modify: `lib/state/facility_repository.dart`
- Modify: `lib/screens/report_detail_screen.dart`

**Interfaces:**
- Produces:
  - `FacilityRepository.claimReportByTechnician`: menolak (`false`) jika `assignedTechnician` sudah terisi.
  - `FacilityRepository.updateReportStatus`: mempertahankan `assignedTechnician` lama jika sudah terisi.
  - `_AdminStatusUpdateSheetBody`: menampilkan field nama teknisi sebagai read-only terkunci (`Key('locked_technician_name_field')`, ikon gembok) saat `report.assignedTechnician` sudah terisi.

- [ ] **Step 1:** Terapkan guard di `FacilityRepository.claimReportByTechnician` dan `updateReportStatus`.
- [ ] **Step 2:** Terapkan tampilan read-only terkunci pada `_AdminStatusUpdateSheetBody` di `lib/screens/report_detail_screen.dart`.

---

### Task 5: Perbarui Test, Tambah Regression Test, & Verifikasi Akhir

**Files:**
- Modify: `test/widget_test.dart`
- Modify: `test/qa_regression_test.dart`

- [ ] **Step 1:** Perbarui test Sign Up di `widget_test.dart` & `qa_regression_test.dart` untuk alur 3 tahap (Email -> OTP -> Data Diri + Prodi + Password, penolakan email terdaftar sebelum OTP, retry NIM duplikat tanpa error `same_password`).
- [ ] **Step 2:** Tambahkan test widget & unit untuk penguncian nama teknisi (UI read-only terkunci di `Diproses -> Diperbaiki` & `Diperbaiki -> Selesai` serta penolakan ubah nama di `claimReportByTechnician` & `updateReportStatus`).
- [ ] **Step 3:** Jalankan `flutter analyze` dan `flutter test` serta verifikasi 0 error dan seluruh test lulus.

