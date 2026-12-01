# Spec: Penambahan Role Teknisi, Manajemen Akun Gabungan Admin, dan Alur 2/4 ke 4/4

## Ringkasan Kebutuhan

1. **Role Baru `Teknisi` (`UserRole.teknisi`)**
   - Akun bawaan baru: ID/username `445566`, password awal `123456` (disimpan dengan `PasswordSecurity.hash`), peran `UserRole.teknisi`.
   - Login tetap menggunakan layar login yang ada (input numerik ID akun + password), lalu masuk ke portal khusus Teknisi dengan tepat **3 menu dock**:
     1. **`Laporan`**: Berisi tab kapsul `Antrian Masuk` (tiket `Diproses` yang belum diambil pelaksananya) dan `Semua Tugas` (seluruh tiket `Diproses`, `Diperbaiki`, `Selesai`) lengkap dengan filter dan pencarian.
     2. **`Statistik`**: Ringkasan KPI kinerja dan grafik sebaran perbaikan.
     3. **`Akun`**: Layar profil teknisi (`ProfileScreen`) untuk melihat info ID, bidang keahlian, ubah password, dan logout.

2. **Pemisahan Alur Tanggung Jawab (Admin vs Teknisi vs Mahasiswa)**
   - **Admin (`1/4 Dilaporkan` -> `2/4 Diproses` atau `Ditolak`)**:
     - Admin hanya memverifikasi laporan baru dan meneruskannya ke antrian tim teknisi (`Diproses`) dengan catatan disposisi wajib (tanpa input nama teknisi maupun foto), atau menolak (`Ditolak`) dengan alasan + foto bukti wajib.
     - Setelah status `Diproses`, `Diperbaiki`, atau `Selesai`, peran Admin hanya memantau (`Lihat Detail Tiket`). Admin tidak lagi mengubah progres perbaikan lapangan.
   - **Teknisi (`2/4 Diproses` -> `3/4 Diperbaiki` atau langsung `4/4 Selesai`)**:
     - Pada tiket `Diproses` yang belum diambil (`assignedTechnician` kosong), Teknisi menekan **Ambil Tugas** dan wajib menginput **Nama Teknisi Pelaksana** serta **Catatan Awal Penanganan** demi transparansi dan pertanggungjawaban.
     - Setelah diambil, Teknisi menindaklanjuti ke **`3/4 Diperbaiki`** atau langsung ke **`4/4 Selesai`** dengan wajib mengisi nama teknisi pelaksana, catatan tindakan, dan foto bukti lapangan.
   - **Mahasiswa (`4/4 Selesai` -> `Tuntas` / `Buka Kembali`)**:
     - Tetap mengonfirmasi selesai (dengan bintang & ulasan wajib) atau membuka kembali (`Buka Kembali` ke `Diproses` agar ditangani lagi oleh teknisi).

3. **Menu Admin Tab `Akun` (Gabungan Mahasiswa & Teknisi)**
   - Tab `Mahasiswa` pada dock Admin berubah label menjadi **`Akun`**, tetap mempertahankan 5 item dock (`Antrian`, `Akun`, `Statistik`, `Gedung`, `Profil`).
   - Di dalam halaman `AdminStudentsScreen`, header memiliki **segmented capsule switcher** (`Mahasiswa` | `Teknisi`) bergaya serupa `StudentReportsListScreen`:
     - Segmen `Mahasiswa`: kelola data mahasiswa (NIM, Prodi, password).
     - Segmen `Teknisi`: kelola akun teknisi (ID/NIP angka, Bidang Keahlian, password), termasuk tambah, edit, ganti/reset password, dan hapus akun non-admin.

