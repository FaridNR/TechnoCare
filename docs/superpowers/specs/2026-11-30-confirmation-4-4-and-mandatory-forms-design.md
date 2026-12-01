# Spec: Konfirmasi Mahasiswa 4/4 & Validasi Form Wajib Penuh

## Ringkasan Kebutuhan

1. **Konfirmasi Penyelesaian oleh Mahasiswa di Tahap 4/4 (`Selesai`)**
   - Admin dapat memindahkan laporan dari `Diperbaiki` (3/4) ke `Selesai` (4/4).
   - Saat status berada pada `Selesai` (4/4), laporan **belum benar-benar tuntas** sebelum mahasiswa pelapor melakukan konfirmasi.
   - Ketika `status == ReportStatus.selesai` dan belum dikonfirmasi mahasiswa (`!isStudentConfirmed`):
     - Lingkaran tahap ke-4 pada `_TicketProgressBar` tetap berpusat putih dengan ring luar hijau (belum terisi penuh) dan menampilkan teks kanan `Menunggu Konfirmasi` (bukan `Tuntas`).
     - Beranda mahasiswa (`StudentHomeScreen`) menampilkan pengingat konfirmasi untuk tiket yang berada di tahap `4/4` menunggu konfirmasi.
     - Halaman detail pelapor (`ReportDetailScreen`) menampilkan banner info serta tombol aksi **Konfirmasi Selesai** (membuka dialog rating 1-5 bintang + ulasan wajib) dan **Buka Kembali** (alasan wajib, mengembalikan status ke `Diproses`).
   - Setelah mahasiswa mengonfirmasi selesai (`isStudentConfirmed = true`), lingkaran tahap ke-4 terisi penuh hijau, label kanan berubah menjadi `Tuntas`, `resolvedAt` tercatat, dan metrik statistik laporan tuntas ikut terhitung.

2. **Validasi Wajib Penuh Tanpa Field Opsional**
   - **Form Buat Laporan Mahasiswa (`CreateReportScreen`)**: seluruh input wajib diisi (kategori, gedung, ruangan, judul, deskripsi), termasuk minimal 1 foto kerusakan sebelum pengiriman dapat dilanjutkan. Validasi yang gagal mempertahankan seluruh input pengguna dan menampilkan pesan error inline di kotak lampiran foto.
   - **Form Tindak Lanjut Admin (`showAdminStatusUpdateSheet`)**:
     - Menghapus seluruh label `(Opsional)` dan auto-fill catatan default saat kosong.
     - Saat status target **`Diproses`**: nama teknisi dan catatan disposisi wajib diisi; **tanpa input foto** (hanya disposisi ke teknisi).
     - Saat status target **`Diperbaiki`**, **`Selesai`**, atau **`Ditolak`**: catatan/alasan tindak lanjut dan foto bukti kondisi/tindak lanjut **wajib** diisi (tanpa pre-fill otomatis dari foto sebelumnya agar admin melampirkan atau memverifikasi bukti aktual).
   - **Dialog Konfirmasi Mahasiswa (`_showStudentRatingDialog` & `_showStudentReopenDialog`)**: rating + ulasan kepuasan (saat konfirmasi) dan alasan reopen (saat buka kembali) wajib diisi tanpa catatan fallback otomatis.

## Perubahan Data & Arsitektur

- `FacilityReport` (`lib/models/facility_models.dart`): tambah field `bool isStudentConfirmed` (default `false`) beserta getter `isWaitingStudentConfirmation` dan `isTrulyCompleted`.
- `FacilityDatabase` (`lib/data/facility_database.dart`): naikkan `_dbVersion` ke `6`, tambah kolom `is_student_confirmed INTEGER NOT NULL DEFAULT 0` beserta migrasi `ALTER TABLE` pada `onUpgrade`.
- `FacilityRepository` (`lib/state/facility_repository.dart`):
  - `updateReportStatus`: saat `nextStatus` bukan konfirmasi pelapor (termasuk saat admin menyetel `selesai`), pastikan `isStudentConfirmed = false` dan `resolvedAt = null`.
  - `completeReportByStudent`: set `status = ReportStatus.selesai`, `isStudentConfirmed = true`, `resolvedAt = now`, serta `rating` & `ratingComment`.
  - `reopenReportByStudent`: kembalikan `status = ReportStatus.diproses`, `isStudentConfirmed = false`, `resolvedAt = null`.
  - `activeReports`, `completedReports`, dan `findSimilarActiveReports`: gunakan `isTrulyCompleted` sebagai penanda tiket benar-benar tuntas.
- `PhotoPickerHelper` (`lib/widgets/photo_picker_sheet.dart`): tambahkan hook `@visibleForTesting` (`testPickedResult`) agar widget test dapat memilih kamera/galeri secara deterministik melalui sheet tanpa platform channel eksternal.

