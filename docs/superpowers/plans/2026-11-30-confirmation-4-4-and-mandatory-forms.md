# Rencana Implementasi: Konfirmasi 4/4 & Validasi Wajib Penuh

## Urutan Kerja (TDD Red -> Green -> Verify)

### Task 1: Siapkan Hook Pengujian Picker & Tambah Test Merah (RED)
1. Tambah `@visibleForTesting Future<PhotoSourceResult?> Function(ImageSource source)? testPickedResult;` pada `PhotoPickerHelper` (`lib/widgets/photo_picker_sheet.dart`) sehingga sheet pemilihan sumber foto tetap tampil nyata di widget test saat mengembalikan asset lokal.
2. Tambah unit & widget test di `test/database_test.dart` dan `test/widget_test.dart`:
   - `database_test.dart`: verifikasi kolom `is_student_confirmed` tersimpan dan termigrasi dengan benar (`updateReportStatus(selesai)` mempertahankan `isStudentConfirmed == false`, `completeReportByStudent` mengubah menjadi `true`, `reopenReportByStudent` mereset menjadi `false`).
   - `widget_test.dart`:
     - `CreateReportScreen`: submit dengan form teks lengkap tapi tanpa foto gagal dengan pesan `'Minimal 1 foto kerusakan wajib dilampirkan'` dan input tidak terhapus; setelah melampirkan foto via sheet, submit berhasil.
     - `showAdminStatusUpdateSheet`:
       - Status `Diproses` tidak menampilkan picker foto, menolak catatan kosong, dan menerima jika teknisi + catatan diisi.
       - Status `Diperbaiki`, `Selesai`, dan `Ditolak` menampilkan picker foto wajib, menolak catatan kosong dan foto kosong, serta menyimpan perubahan jika keduanya terisi.
     - Alur `4/4` konfirmasi mahasiswa:
       - Setelah admin menandai `Selesai`, `_TicketProgressBar` menampilkan tahap `4/4` `Menunggu Konfirmasi` dengan lingkaran 4 masih berlubang putih (`!isCompleted`), `StudentHomeScreen` memunculkan pengingat konfirmasi, dan `ReportDetailScreen` menampilkan tombol `Konfirmasi Selesai` + `Buka Kembali` (dan tidak lagi menampilkan tombol konfirmasi pada tahap `3/4 Diperbaiki`).
       - `Konfirmasi Selesai` mewajibkan isi ulasan lalu mengubah status menjadi benar-benar tuntas (`Tuntas`, lingkaran 4 terisi penuh).
       - `Buka Kembali` di `4/4` mengembalikan tiket ke `Diproses` dan `isStudentConfirmed == false`.
   - Update skenario lama di `test/widget_test.dart` yang sebelumnya mengirim form mahasiswa tanpa foto atau menyimpan modal admin tanpa catatan/foto.
3. Jalankan `flutter test` untuk memastikan test baru gagal (RED) sebelum implementasi dimulai.

### Task 2: Model, Database, & Repository (GREEN Bagian Data)
1. Update `FacilityReport` di `lib/models/facility_models.dart`.
2. Update skema versi 6 + mapping di `lib/data/facility_database.dart`.
3. Update `updateReportStatus`, `completeReportByStudent`, `reopenReportByStudent`, `findSimilarActiveReports`, `activeReports`, dan `completedReports` di `lib/state/facility_repository.dart`.

### Task 3: Stepper Petir, Validasi Form, & UI Konfirmasi 4/4 (GREEN Bagian UI)
1. Update `_TicketProgressBar` & `ReportTicketCard` (`lib/widgets/report_ticket_card.dart`).
2. Update `CreateReportScreen` (`lib/screens/create_report_dialog.dart`) untuk mewajibkan foto + validasi inline.
3. Update `showAdminStatusUpdateSheet`, `_showStudentRatingDialog`, dan action bar `ReportDetailScreen` (`lib/screens/report_detail_screen.dart`).
4. Update `StudentHomeScreen`, `StudentGuideScreen` (`lib/screens/student_views.dart`), serta `AdminDashboardScreen` & `AdminStatsScreen` (`lib/screens/admin_views.dart`).

### Task 4: Verifikasi Akhir
1. Jalankan `flutter analyze --no-fatal-infos` dan pastikan nol error & nol warning.
2. Jalankan `flutter test -r expanded` dan pastikan seluruh test lulus.

