import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:techno_care/main.dart';
import 'package:techno_care/screens/create_report_dialog.dart';
import 'package:techno_care/state/facility_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('TechnoCare UM Auth & Role navigation smoke test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(const TechnoCareApp());
    await tester.pumpAndSettle();

    // 1. Verifikasi halaman awal adalah Halaman Login (bukan langsung dashboard)
    expect(find.text('TechnoCare'), findsOneWidget);
    expect(find.text('Monitoring Fasilitas Universitas Mulia'), findsOneWidget);
    expect(find.text('Ingat Login'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // Toggle centang "Ingat Login"
    await tester.tap(find.text('Ingat Login'));
    await tester.pumpAndSettle();

    // 2. Login sebagai Farid (Mahasiswa) via Quick Chip
    await tester.tap(find.widgetWithText(ActionChip, 'Farid (2411001)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Verifikasi masuk ke Beranda Mahasiswa
    expect(find.text('Farid Noor Rahman'), findsOneWidget);
    expect(find.text('Laporkan Kerusakan Fasilitas'), findsOneWidget);
    expect(find.text('Transparansi Fasilitas Kampus UM'), findsOneWidget);

    // Buka formulir lapor kerusakan dan uji opsi foto (Kamera atau Galeri)
    await tester.tap(find.text('Laporkan Kerusakan Fasilitas'));
    await tester.pumpAndSettle();
    expect(find.text('Lampirkan Foto Kerusakan'), findsOneWidget);
    final pickPhotoBtn = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(pickPhotoBtn);
    await tester.pumpAndSettle();
    await tester.tap(pickPhotoBtn);
    await tester.pumpAndSettle();
    expect(find.text('Ambil dari Kamera'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    // Tutup formulir lapor
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 3. Buka tab Laporan Mahasiswa & Uji Transparansi Laporan Seluruh Mahasiswa
    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Laporan Saya'), findsWidgets);
    expect(find.textContaining('Semua Mahasiswa'), findsWidgets);

    // Beralih ke tab "Semua Mahasiswa" (Laporan Diproses, Diperbaiki, Selesai dari seluruh mahasiswa)
    await tester.tap(find.textContaining('Semua Mahasiswa'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan Seluruh Mahasiswa'), findsOneWidget);
    expect(find.textContaining('Saya Juga Mengalami'), findsWidgets);

    // Uji filter sejajar Status & Gedung (Drop-down ke bawah saat diklik)
    expect(find.text('Semua Status'), findsOneWidget);
    expect(find.text('Semua Gedung'), findsOneWidget);

    // Buka dropdown status dan pilih Diproses
    await tester.tap(find.text('Semua Status'));
    await tester.pumpAndSettle();
    expect(find.text('Diproses'), findsWidgets);
    await tester.tap(find.text('Diproses').last);
    await tester.pumpAndSettle();
    expect(find.text('Diproses'), findsWidgets);

    // Buka dropdown gedung dan pilih Gedung Putih
    await tester.tap(find.text('Semua Gedung'));
    await tester.pumpAndSettle();
    expect(find.text('Gedung Putih'), findsWidgets);
    await tester.tap(find.text('Gedung Putih').last);
    await tester.pumpAndSettle();

    // Tombol reset filter muncul dan dapat diklik
    expect(find.byTooltip('Reset Filter'), findsOneWidget);
    await tester.tap(find.byTooltip('Reset Filter'));
    await tester.pumpAndSettle();

    // Verifikasi filter telah direset ke default
    expect(find.text('Semua Status'), findsOneWidget);
    expect(find.text('Semua Gedung'), findsOneWidget);
    expect(find.byTooltip('Reset Filter'), findsNothing);

    // 4. Buka tab Panduan (Pastikan alur 4 tahap tersedia dan kontak cepat sudah terhapus)
    await tester.tap(find.text('Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Alur Monitoring Fasilitas Kampus'), findsOneWidget);
    expect(find.text('Posko Keamanan & Satpam UM'), findsNothing);

    // 5. Buka tab Profil
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Password Akun'), findsOneWidget);
    expect(find.text('Password Saat Ini'), findsOneWidget);

    // 6. Logout untuk kembali ke Halaman Login
    await tester.tap(find.text('Keluar dari Akun (Logout)'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Logout'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    // Verifikasi kembali ke Halaman Login dengan tombol Login
    expect(find.text('Monitoring Fasilitas Universitas Mulia'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // 7. Login sebagai Admin Sarpras via Quick Chip
    await tester.tap(find.widgetWithText(ActionChip, 'Admin Sarpras'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Verifikasi Dashboard Admin
    expect(find.text('Antrian Sarpras UM'), findsOneWidget);
    expect(find.text('Perbarui Status'), findsWidgets);

    // Filter ke Semua Antrian agar tiket Diproses terlihat
    await tester.tap(find.text('Semua Antrian'));
    await tester.pumpAndSettle();

    // Buka Modal Perbarui Status tiket Diproses (menuju Diperbaiki)
    await tester.tap(find.text('Perbarui Status').first);
    await tester.pumpAndSettle();
    expect(find.text('Pilih Status Baru'), findsOneWidget);
    expect(find.text('Lampirkan Foto Bukti Lapangan'), findsOneWidget);

    // Uji picker foto teknisi (Kamera atau Galeri)
    final adminPickBtn = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(adminPickBtn);
    await tester.pumpAndSettle();
    await tester.tap(adminPickBtn);
    await tester.pumpAndSettle();
    expect(find.text('Ambil dari Kamera'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    // Simpan pembaruan status ke Diperbaiki langsung tanpa hambatan
    final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Diperbaiki');
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    // Verifikasi status berhasil diperbarui dan snackbar muncul
    expect(find.textContaining('berhasil diperbarui ke Diperbaiki'), findsOneWidget);

    expect(find.text('Mahasiswa'), findsOneWidget);
    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);

    // Buka tab Mahasiswa (Manajemen Pengguna oleh Admin)
    await tester.tap(find.text('Mahasiswa'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Data Mahasiswa'), findsOneWidget);
    expect(find.text('Input Mahasiswa'), findsOneWidget);

    // Buka tab Gedung (Master Data 5 Gedung)
    await tester.tap(find.text('Gedung'));
    await tester.pumpAndSettle();
    expect(find.text('5 Gedung Resmi Universitas Mulia'), findsOneWidget);
    expect(find.text('Gedung Putih'), findsOneWidget);
    expect(find.text('Gedung Chengho'), findsOneWidget);
    expect(find.text('Gedung FEB'), findsOneWidget);
    expect(find.text('Gedung Teknik'), findsOneWidget);
    expect(find.text('Domain Radio'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('Responsive ultra-compact 320px viewport zero overflow test', (WidgetTester tester) async {
    // Ultra-compact 320x568 (iPhone SE 1st gen)
    tester.view.physicalSize = const Size(320 * 2, 568 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(const TechnoCareApp());
    await tester.pumpAndSettle();

    // Login screen di 320px
    expect(find.text('TechnoCare'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // Pastikan chip terlihat pada scroll view lalu tap
    final faridChip = find.widgetWithText(ActionChip, 'Farid (2411001)');
    await tester.ensureVisible(faridChip);
    await tester.pumpAndSettle();
    await tester.tap(faridChip);
    await tester.pumpAndSettle();

    final loginBtn = find.widgetWithText(ElevatedButton, 'Login');
    await tester.ensureVisible(loginBtn);
    await tester.pumpAndSettle();
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

    expect(find.text('Farid Noor Rahman'), findsOneWidget);

    // Buka tab laporan di 320px dan pastikan tidak overflow
    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Semua Mahasiswa'), findsWidgets);

    await tester.tap(find.textContaining('Semua Mahasiswa'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan Seluruh Mahasiswa'), findsOneWidget);

    // Uji scroll ke atas: Judul ikut tergulung ke atas, menyisakan search dan filter
    await tester.drag(find.byType(Card).first, const Offset(0, -100), warnIfMissed: false);
    await tester.pumpAndSettle();
    // Search bar dan filter tetap standby dan terlihat
    expect(find.byType(TextField), findsOneWidget);
    expect(find.textContaining('Laporan Saya'), findsWidgets);
    expect(find.textContaining('Semua Mahasiswa'), findsWidgets);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('CreateReportScreen resets form upon successful submission', (WidgetTester tester) async {
    final repo = FacilityRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: CreateReportScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lampirkan Foto Kerusakan'), findsOneWidget);
    expect(find.text('Bisa pilih lebih dari 1 foto (Kamera/Galeri)'), findsOneWidget);

    // Isi formulir
    final roomField = find.byType(TextFormField).at(0);
    final titleField = find.byType(TextFormField).at(1);
    final descField = find.byType(TextFormField).at(2);

    await tester.enterText(roomField, 'Ruang C-302');
    await tester.enterText(titleField, 'Kipas Angin Rusak');
    await tester.enterText(descField, 'Kipas angin mengeluarkan asap.');
    await tester.pumpAndSettle();

    // Kirim laporan
    final submitBtn = find.widgetWithText(ElevatedButton, 'Kirim Laporan Kerusakan');
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Pastikan dialog sukses muncul
    expect(find.text('Laporan Diterima'), findsOneWidget);
    expect(find.textContaining('Kode Laporan:'), findsOneWidget);

    // Tutup dialog
    await tester.tap(find.text('Ke Beranda'));
    await tester.pumpAndSettle();

    // Verifikasi form sudah dikosongkan seketika
    expect(find.text('Ruang C-302'), findsNothing);
    expect(find.text('Kipas Angin Rusak'), findsNothing);
    expect(find.text('Kipas angin mengeluarkan asap.'), findsNothing);
  });
}
