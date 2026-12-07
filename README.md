# TechnoCare

Aplikasi monitoring dan pelaporan kerusakan fasilitas kampus Universitas Mulia.
Data, login, foto, dan update realtime memakai [Supabase](https://supabase.com).

## Setup Supabase (sekali saja)

1. **Buat project** di [supabase.com/dashboard](https://supabase.com/dashboard). Region terdekat: Southeast Asia (Singapore).

2. **Buat tabel dan aturan akses.** Pilih salah satu:
   - Dashboard: buka **SQL Editor**, tempel isi `supabase/migrations/20261204000000_init_technocare.sql`, Run. Lalu tempel `supabase/seed.sql`, Run.
   - Supabase CLI:
     ```bash
     supabase login
     supabase init          # membuat supabase/config.toml, migrasi yang ada tidak diubah
     supabase link --project-ref <project-ref>
     supabase db push --include-seed
     ```

3. **Matikan pendaftaran bebas.** Authentication > Sign In / Providers > matikan *Allow new users to sign up*.
   Akun baru hanya dibuat admin dari aplikasi.

4. **Deploy fungsi pengelola akun** (dipakai admin untuk tambah akun, ganti password, hapus akun):
   ```bash
   supabase functions deploy admin-users
   ```

5. **Isi konfigurasi aplikasi.** Salin `supabase.config.example.json` menjadi `supabase.config.json`,
   lalu isi dari Project Settings > API Keys:
   - `SUPABASE_URL`: Project URL
   - `SUPABASE_PUBLISHABLE_KEY`: publishable key (`sb_publishable_...`) atau anon key lama

   File ini sudah masuk `.gitignore`. Jangan pernah memasukkan *secret key* / *service role key* ke aplikasi.

## Menjalankan

```bash
flutter pub get
flutter run --dart-define-from-file=supabase.config.json
# atau di Chrome:
./jalankan_web.sh
```

Akun internal bawaan dari `seed.sql` (ganti passwordnya setelah login pertama):

| Role      | Username | Password awal |
|-----------|----------|---------------|
| Admin     | admin    | 123456        |
| Teknisi   | teknisi1 | 123456        |

Mahasiswa mendaftar mandiri melalui tab **Sign Up** menggunakan email resmi `@students.universitasmulia.ac.id` dan verifikasi OTP email.

## Cara kerjanya

- **Login & Sign Up**: mahasiswa daftar sendiri (Nama, NIM, Prodi, Email `@students.universitasmulia.ac.id`, Nomor Telepon, Password) lalu verifikasi OTP 6 digit dari email, dan dapat login memakai Email kampus atau NIM. Lupa password mengirim tautan reset ke email kampus. Admin (`admin`) dan teknisi (`teknisi1`, `teknisi2`, dst.) login memakai username mereka; admin hanya dapat melihat data mahasiswa (read-only) dan hanya mengelola akun teknisi.
- **Hak akses** diatur Row Level Security di database, bukan hanya di aplikasi: mahasiswa hanya bisa mengubah status, konfirmasi, dan rating laporannya sendiri; notifikasi hanya terbaca oleh penerimanya; master gedung dan kategori hanya bisa diubah admin.
- **Kode laporan** (`LP-2026-0001`) dibuat server, jadi tidak bentrok walau dua mahasiswa melapor bersamaan.
- **Foto** laporan dan foto bukti perbaikan di-upload ke bucket Storage `report-photos`.
- **Realtime**: laporan, status, dan notifikasi baru langsung muncul di HP lain yang sedang membuka aplikasi.

## Test

```bash
flutter test                # logika aplikasi, memakai server tiruan di memori
supabase test db            # aturan akses database (butuh Supabase lokal: supabase start)
```
