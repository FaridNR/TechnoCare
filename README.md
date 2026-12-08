# TechnoCare

Aplikasi monitoring dan pelaporan kerusakan fasilitas kampus Universitas Mulia.
Data, autentikasi, penyimpanan foto, dan pembaruan realtime berjalan di atas [Supabase](https://supabase.com).

## Setup Supabase (sekali saja)

1. **Buat project** di [supabase.com/dashboard](https://supabase.com/dashboard). Region terdekat: Southeast Asia (Singapore) atau Asia Pacific.

2. **Jalankan seluruh migrasi database** (semua file di `supabase/migrations/` secara berurutan):
   - Supabase CLI (disarankan):
     ```bash
     supabase login
     supabase link --project-ref <project-ref>
     supabase db push
     ```
   - Atau jalankan seluruh file di `supabase/migrations/` secara berurutan melalui **SQL Editor** di Dashboard.
   - Catatan migrasi baru di project lain: sesuaikan project ref pada fungsi `private.is_valid_report_photo_url()` di `supabase/migrations/20261207010000_security_hardening_p6_p8.sql` agar cocok dengan URL Storage project Supabase kamu.
   - Untuk environment lokal/pengembangan, akun awal dan master gedung/kategori dapat diisi lewat `supabase/seed.sql` (wajib segera ganti password akun internal di environment production).

3. **Konfigurasi Authentication di Supabase Dashboard:**
   - **Sign In / Providers > Email**: aktifkan pendaftaran email beserta **Confirm email** (verifikasi OTP). Trigger database `handle_new_user()` otomatis membatasi pendaftaran publik hanya untuk domain `@students.universitasmulia.ac.id` dan mewajibkan verifikasi OTP sebelum pembuatan profil lewat RPC `complete_student_profile()`.
   - **Email Templates > Confirm signup** dan **Magic Link**: pastikan kedua template mencantumkan `{{ .Token }}` agar kode OTP 6 digit muncul di email mahasiswa.
   - **URL Configuration > Redirect URLs**: tambahkan `technocare://reset-callback` agar tautan reset password di Android/iOS kembali ke aplikasi.
   - **Security**: aktifkan *Leaked Password Protection*.

4. **Deploy seluruh Edge Functions** (konfigurasi `verify_jwt` tersimpan di `supabase/config.toml`):
   ```bash
   supabase functions deploy admin-users
   supabase functions deploy auth-login --no-verify-jwt
   supabase functions deploy auth-signup-otp --no-verify-jwt
   supabase functions deploy delete-account
   ```

5. **Isi konfigurasi aplikasi.** Salin `supabase.config.example.json` menjadi `supabase.config.json`,
   lalu isi dari **Project Settings > API Keys**:
   - `SUPABASE_URL`: Project URL
   - `SUPABASE_PUBLISHABLE_KEY`: publishable key (`sb_publishable_...`) atau anon key

   File `supabase.config.json` sudah masuk `.gitignore`. Jangan pernah memasukkan `service_role` / secret key ke aplikasi atau repositori.

## Menjalankan

```bash
flutter pub get
flutter run --dart-define-from-file=supabase.config.json
# atau di Chrome:
./jalankan_web.sh
```

- **Mahasiswa**: mendaftar mandiri melalui tab **Sign Up** menggunakan email resmi `@students.universitasmulia.ac.id` dan verifikasi kode OTP email.
- **Admin & Teknisi Sarpras**: akun internal dikelola oleh administrator sistem (jangan gunakan password bawaan di environment production).

## Build Rilis Android (Play Store)

Siapkan `android/key.properties` dan keystore rilis (`*.jks`, keduanya sudah masuk `.gitignore` dan wajib di-backup aman di luar repositori), lalu jalankan:

```bash
flutter build appbundle --release --dart-define-from-file=supabase.config.json
```

Halaman Kebijakan Privasi (`docs/privacy-policy.html`) dan Penghapusan Akun (`docs/delete-account.html`) tersedia di folder `docs/` dan siap ditayangkan melalui GitHub Pages (branch `main`, folder `/docs`).

## Cara Kerjanya

- **Autentikasi & Profil**: mahasiswa mendaftar mandiri dalam 3 tahap (verifikasi email `@students.universitasmulia.ac.id` -> masukkan kode OTP 6 digit -> lengkapi Nama, NIM, Program Studi, Nomor Telepon, dan Password minimal 8 karakter), lalu masuk memakai Email kampus atau NIM. Mahasiswa dapat mengubah nomor telepon/prodi, mengganti password, meminta reset password via email kampus, serta menghapus akun secara permanen langsung dari menu **Profil**. Admin melihat data mahasiswa secara read-only dan hanya mengelola akun teknisi.
- **Hak Akses (RLS)**: diatur langsung di PostgreSQL dengan Row Level Security. Mahasiswa hanya dapat membaca profil miliknya sendiri, memperbarui konfirmasi/rating laporannya sendiri, dan membaca notifikasi miliknya. Master gedung dan kategori hanya dapat diubah oleh Admin.
- **Kode Laporan**: kode unik (`LP-2026-0001`) dibuat di server melalui trigger database agar tidak bentrok saat beberapa pengguna melapor bersamaan.
- **Foto & Bukti Perbaikan**: foto laporan dan foto bukti penanganan diunggah ke bucket Storage `report-photos`.
- **Realtime**: laporan baru, perubahan status, dan notifikasi langsung tersinkronisasi antar perangkat yang sedang aktif.

## Pengujian

```bash
flutter analyze             # analisis statis Dart/Flutter
flutter test                # pengujian unit & widget dengan backend tiruan di memori
supabase test db            # pengujian RLS & trigger database (butuh Supabase lokal: supabase start)
```
