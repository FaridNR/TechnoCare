# Rencana Implementasi: Role Teknisi & Pemisahan Alur Penanganan

## Urutan Kerja (TDD Red -> Green -> Verify)

### Task 1: Tambah Test Merah (RED)
1. Tambah test widget & alur di `test/widget_test.dart`:
   - Login default teknisi `445566` / `123456` menampilkan 3 tab dock (`Laporan`, `Statistik`, `Akun`) dan menyembunyikan tab `Gedung`/`Antrian`.
   - Menu `Akun` di Admin menampilkan switcher `Mahasiswa` | `Teknisi` dan mendukung tambah akun teknisi baru oleh admin.
   - Alur end-to-end 3 peran: Mahasiswa lapor (`Dilaporkan`) -> Admin teruskan (`Diproses`, tanpa input teknisi/foto, lalu tombol ubah status terkunci pada Admin) -> Teknisi `Ambil Tugas` wajib isi nama penanggung jawab & catatan -> Teknisi langsung selesaikan ke `4/4 Selesai` (wajib foto & catatan) -> Mahasiswa konfirmasi tuntas.
2. Jalankan `flutter test` untuk melihat kegagalan RED sebelum implementasi.

### Task 2: Model, Database v7, Seed, & Repository (GREEN Bagian Data)
1. Tambah `UserRole.teknisi` dan `isTeknisi` pada `AppUser` di `lib/models/facility_models.dart`.
2. Tambah akun default teknisi `445566` / `123456` di `lib/data/facility_mock_data.dart` dan migrasi v7 di `lib/data/facility_database.dart`.
3. Implementasikan CRUD teknisi, RBAC `updateReportStatus` per peran, `claimReportByTechnician`, serta scope notifikasi `'teknisi'` di `lib/state/facility_repository.dart`.

### Task 3: UI Teknisi, Menu Akun Admin, & Update Navigasi (GREEN Bagian UI)
1. Buat `lib/screens/technician_views.dart` (`TechnicianDashboardScreen`, modal `showTechnicianClaimSheet`, & pemakaian ulang statistik `AdminStatsScreen` mode teknisi).
2. Perbarui `lib/screens/admin_students_screen.dart` dengan segmented switcher `Mahasiswa` | `Teknisi` serta form tambah/edit akun teknisi.
3. Perbarui `lib/screens/admin_views.dart` (Admin hanya menindaklanjuti `Dilaporkan`, sisanya mode pantau), `lib/screens/report_detail_screen.dart` (action bar & modal sesuai peran Admin/Teknisi/Mahasiswa), `lib/screens/profile_screen.dart`, `lib/screens/student_views.dart` (panduan), dan `lib/main.dart` (3 dock teknisi + label `Akun` di dock admin).

### Task 4: Perbarui Test Terkait & Verifikasi Akhir
1. Perbarui test lama di `test/database_test.dart` dan `test/widget_test.dart` yang sebelumnya memakai Admin untuk status `Diperbaiki`/`Selesai` atau asumsi jumlah akun awal = `2` agar mencerminkan RBAC 3 peran (`2411001`, `112233`, `445566`).
2. Jalankan `flutter analyze --no-fatal-infos` dan `flutter test -r expanded`.

