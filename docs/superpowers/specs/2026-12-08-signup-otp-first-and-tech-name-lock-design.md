# Spec: Sign Up 3 Tahap (Email -> OTP -> Data Diri & Password) dan Kunci Nama Teknisi

## 1. Tujuan & Alasan
1. **Sign Up Mahasiswa Verifikasi Email Terlebih Dahulu**:
   Mahasiswa cukup memasukkan email resmi kampus `@students.universitasmulia.ac.id` lebih dulu dan memverifikasinya dengan kode OTP 6 digit. Hanya setelah kepemilikan email kampus terverifikasi, mahasiswa diminta mengisi data diri (Nama Lengkap, NIM, Program Studi, Nomor Telepon) dan membuat Password (minimal 8 karakter).
   - Mengurangi friksi input sia-sia jika email bukan domain kampus atau tidak bisa menerima OTP.
   - Mencegah pengisian profil/NIM sebelum email kampus benar-benar terverifikasi.
2. **Penguncian Nama Teknisi Pelaksana Setelah Ambil Tugas**:
   Saat Teknisi pertama kali mengambil tiket (`Ambil Tugas` di status `Diproses`), teknisi wajib mengisi *Nama Teknisi yang Memperbaiki*. Pada seluruh tahap selanjutnya (`Diproses -> Diperbaiki`, `Diperbaiki -> Selesai`, termasuk setelah mahasiswa melakukan `Reopen`), nama teknisi tersebut langsung terkunci (*read-only*) dan tidak dapat diubah lagi demi kejelasan tanggung jawab.

## 2. Goals, Non-Goals, dan Anti-Goals
- **Goals**:
  - Alur Sign Up mahasiswa menjadi 3 tahap jelas: `1. Email Kampus` -> `2. Verifikasi OTP 6 Digit` -> `3. Lengkapi Data Diri & Buat Password`.
  - Email yang sudah memiliki profil terdaftar langsung ditolak sebelum mengirim OTP.
  - Mahasiswa yang berhenti di tengah jalan (sudah verifikasi OTP, belum isi data diri) dapat melanjutkan pengisian profil dengan mengulang verifikasi email/OTP tanpa akun rusak, dan selama profil belum lengkap seluruh tabel aplikasi tetap terkunci oleh RLS.
  - Nama teknisi (`assigned_technician`) terkunci di 3 lapis: UI modal `Perbarui Status`, `FacilityRepository`, dan trigger PostgreSQL `guard_report_update()`.
- **Non-Goals**:
  - Tidak mengubah alur login (Email/NIM/username + password), lupa password, maupun manajemen akun teknisi oleh Admin.
  - Tidak mengubah alur konfirmasi 4/4 oleh Mahasiswa atau batas minimal password (tetap 8 karakter).
- **Anti-Goals**:
  - Akun setengah terdaftar (sudah OTP, belum isi data diri) tidak boleh bisa membaca data tabel `reports`, `buildings`, `categories`, atau `notifications`.
  - Email yang sudah terdaftar aktif tidak boleh dikirimi OTP login lewat tab Sign Up.
  - Teknisi tidak boleh bisa mengakali penguncian nama lewat panggilan API PostgREST langsung.

## 3. Batasan Teknis (Constraints)
- Stack: Flutter 3.x+ (`supabase_flutter`), PostgreSQL + Supabase Auth + Edge Functions (Deno/TypeScript).
- Domain mahasiswa wajib: `@students.universitasmulia.ac.id` (regex ketat `^[a-z0-9._%+-]+@students\.universitasmulia\.ac\.id$`).
- Batas minimal password: `minPasswordLength = 8` (maks 128 karakter).
- Edge Function baru wajib memakai pola keamanan yang sama dengan fungsi eksisting: CORS allowlist (`ALLOWED_ORIGINS` + localhost + `faridnr.github.io` + native client tanpa `Origin`), `POST` only, batas payload 16 KB, `Cache-Control: no-store`, dan server-side rate limiting melalui `public.auth_login_attempts`.
- Penguncian `assigned_technician` tidak boleh merusak skenario di mana laporan `Diproses` belum diambil (`old.assigned_technician is null` atau string kosong tetap wajib boleh diisi saat `Ambil Tugas`).

## 4. Pendekatan yang Dipertimbangkan (Approaches)
- **Opsi A (Dipilih): Edge Function `auth-signup-otp` + `verifyOTP(OtpType.email)` + RPC `complete_student_profile()`**
  - Sebelum kirim OTP, Edge Function `auth-signup-otp` mengecek `public.profiles` apakah email sudah terdaftar aktif. Jika sudah terdaftar -> balas `409 already_registered` tanpa mengirim email OTP. Jika belum -> terapkan rate limit dan panggil `signInWithOtp(email, shouldCreateUser: true)`.
  - Setelah OTP terverifikasi di client (`verifyOTP(type: OtpType.email)`), client menampilkan langkah ke-3 (**Lengkapi Data Diri & Password**), lalu menjalankan `updateUser(password)` + RPC `complete_student_profile(p_name, p_nim, p_prodi, p_phone)`.
  - *Trade-off*: menambah 1 Edge Function + 1 migrasi SQL, tetapi memberi UX paling rapi (email terdaftar langsung ditolak sebelum OTP), anti OTP-bombing di sisi server, dan validasi profil + NIM tetap aman di PostgreSQL.
- **Opsi B (Ditolak): `signInWithOtp` langsung dari client tanpa Edge Function**
  - Lebih sedikit file, tetapi email yang sudah terdaftar tetap dikirimi OTP login lewat tab Sign Up dan tidak ada rate limit aplikasi khusus pengiriman OTP pendaftaran.

## 5. Rancangan Detail

### Bagian A: Alur Sign Up 3 Tahap (Email -> OTP -> Data Diri & Password)

```text
[Tab Sign Up - Langkah 1/3]
  Input: Email Kampus (@students.universitasmulia.ac.id)
  Tombol: "Kirim Kode OTP"
        |
        v (Edge Function auth-signup-otp)
        |-- Email sudah punya profil -> Error 409 ("Email sudah terdaftar, silakan Login")
        |-- Rate limit terlampaui    -> Error 429
        |-- Valid & belum berprofil  -> Kirim OTP 6 digit -> lanjut Langkah 2/3
        v
[Langkah 2/3 - Verifikasi Email OTP]
  Email target (read-only) + Input Kode OTP (6 digit) + Kirim Ulang (cooldown 60 dtk)
  Tombol: "Verifikasi OTP"
        |
        v (supabase.auth.verifyOTP(type: OtpType.email))
        |-- OTP valid -> sesi Auth aktif (belum punya row public.profiles) -> lanjut Langkah 3/3
        v
[Langkah 3/3 - Lengkapi Data Diri & Buat Password]
  Email terverifikasi (badge read-only)
  Input:
    - Nama Lengkap (maks 80 karakter)
    - NIM (angka, 4-20 digit)
    - Program Studi (dropdown campusProdiList)
    - Nomor Telepon (angka, min 9 digit)
    - Password (min 8 karakter) + Konfirmasi Password
  Tombol: "Selesaikan Pendaftaran"
        |
        v
  1. auth.updateUser(password) (abaikan error same_password bila retry setelah NIM bentrok)
  2. RPC public.complete_student_profile(p_name, p_nim, p_prodi, p_phone)
     - Validasi auth.uid() aktif, email terverifikasi, domain @students.universitasmulia.ac.id
     - Validasi belum punya profil, panjang input, format NIM & telepon, keunikan NIM
     - INSERT ke public.profiles dengan role terkunci 'mahasiswa'
  3. Muat snapshot & masuk MainPortalScreen
```

#### Perubahan Backend (Bagian A)
1. **Migrasi SQL baru**:
   - **Perbarui `public.handle_new_user()`**:
     - Tetap melewati `managed_by = 'admin'` dan `invited_at is not null`.
     - Tetap menolak keras email di luar regex `^[a-z0-9._%+-]+@students\.universitasmulia\.ac\.id$` (errcode `22023`).
     - Jika `raw_user_meta_data` lengkap (untuk kompatibilitas mundur / tes langsung), tetap boleh membuat profil seperti sebelumnya; **jika `raw_user_meta_data` kosong** (jalur `signInWithOtp`), izinkan pembuatan `auth.users` tanpa membuat baris `public.profiles` terlebih dahulu.
   - **Tambah RPC `public.complete_student_profile(p_name text, p_nim text, p_prodi text, p_phone text)`**:
     - `SECURITY DEFINER`, `set search_path = ''`, `revoke execute from public, anon`, `grant execute to authenticated`.
     - Verifikasi `auth.uid() is not null`.
     - Baca `email` dan `email_confirmed_at` dari `auth.users where id = auth.uid()`.
     - Wajib `email_confirmed_at is not null` dan `email ~ '^[a-z0-9._%+-]+@students\.universitasmulia\.ac\.id$'`.
     - Wajib belum ada baris di `public.profiles where id = auth.uid()` (cegah overwrite profil lama).
     - Validasi panjang & format: `name` (1..100), `nim` (`^[0-9]{4,20}$`), `prodi` (1..100), `phone` (min 9 digit, maks 25 karakter).
     - Cek keunikan NIM (`lower(username) = lower(v_nim)` atau `lower(coalesce(nim, '')) = lower(v_nim)` -> errcode `23505`).
     - Insert ke `public.profiles (id, username, role, name, nim, prodi, email, phone)` dengan `role = 'mahasiswa'`.
2. **Edge Function `supabase/functions/auth-signup-otp/index.ts`** (`verify_jwt: false`):
   - Validasi CORS allowlist, `POST` only, payload <= 16 KB, regex email `@students.universitasmulia.ac.id`.
   - Rate limit via `public.auth_login_attempts`: `signup_otp:<email>` (maks 5x per 10 menit -> kunci 5 menit) dan `signup_ip:<ip>` (maks 15x per 10 menit -> kunci 5 menit).
   - Cek `public.profiles` (`ilike`/exact lowercase `email`): jika sudah ada -> `409 already_registered`.
   - Panggil `publicClient.auth.signInWithOtp({ email: cleanEmail, options: { shouldCreateUser: true } })` -> balas `200 { ok: true }`.
3. **Catatan Konfigurasi Supabase Auth**:
   - Pastikan template email **Magic Link** (dan **Confirm signup**) di Supabase Dashboard menampilkan kode 6 digit `{{ .Token }}` agar mahasiswa langsung mendapat kode OTP saat mendaftar dengan `signInWithOtp`.

#### Perubahan Client Flutter (Bagian A)
- **`lib/data/facility_database.dart`**:
  - `requestStudentSignupOtp(String email)`: memanggil Edge Function `auth-signup-otp` (memetakan `409 already_registered`, `429 rate_limited`, dan error jaringan).
  - `verifyStudentSignupEmailOtp({required String email, required String token})`: memanggil `_client.auth.verifyOTP(type: OtpType.email, email: ..., token: ...)` lalu mengecek apakah user sudah punya profil di `profiles` (mengembalikan status siap isi profil).
  - `completeStudentSignupProfile({required String name, required String nim, required String prodi, required String phone, required String password})`: memanggil `updateUser(UserAttributes(password: password))` (toleran terhadap `same_password` saat retry) lalu `_client.rpc('complete_student_profile', params: ...)`.
- **`lib/state/facility_repository.dart`**:
  - Tambah state `_isSignupProfilePending` + `_pendingSignupEmail` agar UI tetap di langkah 3 dengan aman (dan tombol batal memanggil `signOut()`).
  - Method `requestStudentSignupOtp(email)`, `verifyStudentSignupOtp(email, token)`, `resendStudentSignupOtp(email)`, `completeStudentSignupProfile(...)`, `cancelStudentSignupProfile()`.
- **`lib/screens/login_screen.dart`**:
  - Tambah mode `_AuthViewMode.completeProfile`.
  - `_buildSignUpForm()` menjadi Langkah 1/3 (hanya Email Kampus + tombol `Kirim Kode OTP` + indikator 3 tahap ringkas).
  - `_buildVerifyOtpForm()` menjadi Langkah 2/3 (setelah OTP valid, otomatis berpindah ke `_AuthViewMode.completeProfile`).
  - `_buildCompleteProfileForm()` menjadi Langkah 3/3 (Nama Lengkap, NIM, Program Studi, Nomor Telepon, Password min 8 karakter, Konfirmasi Password, tombol `Selesaikan Pendaftaran`, dan tombol batal kembali ke Login).

---

### Bagian B: Kunci Nama Teknisi Setelah Ambil Tugas

```text
[Tahap 2/4: Diproses (belum diambil)]
  Teknisi klik "Ambil Tugas" -> showTechnicianClaimSheet
  Input: Nama Teknisi (WAJIB, bisa diketik) + Catatan Awal
        |
        v (assignedTechnician tersimpan, mis. "Mas Hendra")
[Tahap 2/4 -> 3/4 (Diperbaiki) & 3/4 -> 4/4 (Selesai) & setelah Reopen]
  Teknisi klik "Perbarui Status" -> showAdminStatusUpdateSheet
  Field Nama Teknisi: TERKUNCI (read-only, ikon gembok, tidak bisa diedit)
  Menampilkan: "Mas Hendra" + keterangan "Terkunci dari pengambilan tugas awal"
```

#### Perubahan 3 Lapis (Bagian B)
1. **Database (`guard_report_update()` dalam migrasi SQL yang sama)**:
   - Pada blok `if v_role = 'teknisi'`:
     Jika `old.assigned_technician is not null and trim(old.assigned_technician) <> ''` dan `new.assigned_technician is distinct from old.assigned_technician`, lempar error `42501`:
     `'Nama teknisi yang mengerjakan sudah terkunci dan tidak dapat diubah'`.
2. **State/Repository (`lib/state/facility_repository.dart`)**:
   - Di `claimReportByTechnician(...)`: tolak (`return false`) jika `report.assignedTechnician` sudah terisi (`trim().isNotEmpty`) sehingga nama teknisi awal tidak bisa ditimpa lewat klaim ulang.
   - Di `updateReportStatus(...)`: saat `user.isTeknisi`, jika `report.assignedTechnician` sudah terisi (`trim().isNotEmpty`), pertahankan nilai lama dan abaikan `assignedTechnician` yang dikirim caller (hanya isi jika memang masih kosong).
3. **UI (`lib/screens/report_detail_screen.dart`)**:
   - Di `_AdminStatusUpdateSheetBody`: cek `final isTechnicianLocked = widget.isTechnicianMode && (report.assignedTechnician?.trim().isNotEmpty ?? false);`.
   - Jika `isTechnicianLocked == true`, tampilkan field *Nama Teknisi yang Memperbaiki* dalam kondisi **terkunci** (`readOnly: true`, `enabled: false`, latar `AppTheme.surfaceMuted`, `suffixIcon: Icon(Icons.lock_outline_rounded)`, `helperText: 'Terkunci sesuai nama teknisi saat mengambil tugas awal'`) dan saat submit selalu kirim `report.assignedTechnician`.

## 6. Diserahkan ke Implementer / Rencana Kerja
- Penamaan key widget baru untuk langkah 3 (`complete_profile_*`) dan penyesuaian test eksisting (`widget_test.dart`, `qa_regression_test.dart`, `fake_facility_database.dart`, `rls_test.sql`).
- Pengecekan ulang kompatibilitas responsif pada layar 320px/390px untuk form Sign Up 3 tahap dan modal status teknisi terkunci.
