import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:techno_care/main.dart';
import 'package:techno_care/models/facility_models.dart';
import 'package:techno_care/screens/create_report_dialog.dart';
import 'package:techno_care/screens/login_screen.dart';
import 'package:techno_care/screens/student_views.dart';
import 'package:techno_care/state/facility_repository.dart';
import 'package:techno_care/widgets/campus_background.dart';
import 'package:techno_care/widgets/splash_screen.dart';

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

    // Uji tombol bulat filter & menu memanjang ke kanan
    final filterCircleBtn = find.byKey(const Key('filter_circle_button'));
    expect(filterCircleBtn, findsOneWidget);
    expect(find.byKey(const Key('filter_expanded_menu')), findsNothing);

    // Ketuk tombol bulat untuk membuka menu filter & pencarian
    await tester.tap(filterCircleBtn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter_expanded_menu')), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);

    // Buka dropdown status dan pilih Diproses
    await tester.tap(find.text('Status'));
    await tester.pumpAndSettle();
    expect(find.text('Semua Status'), findsOneWidget);
    expect(find.text('Diproses'), findsWidgets);
    await tester.tap(find.text('Diproses').last);
    await tester.pumpAndSettle();
    expect(find.text('Diproses'), findsWidgets);

    // Buka dropdown gedung dan pilih Gedung Putih
    await tester.ensureVisible(find.text('Gedung'));
    await tester.tap(find.text('Gedung'));
    await tester.pumpAndSettle();
    expect(find.text('Semua Gedung'), findsOneWidget);
    expect(find.text('Gedung Putih'), findsWidgets);
    await tester.tap(find.text('Gedung Putih').last);
    await tester.pumpAndSettle();

    // Tombol reset filter muncul dan dapat diklik
    expect(find.byTooltip('Reset Semua Filter'), findsOneWidget);
    await tester.tap(find.byTooltip('Reset Semua Filter'));
    await tester.pumpAndSettle();

    // Verifikasi filter telah direset ke default
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);
    expect(find.byTooltip('Reset Semua Filter'), findsNothing);

    // Tutup menu filter kembali dengan mengetuk tombol bulat
    await tester.tap(filterCircleBtn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter_expanded_menu')), findsNothing);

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

    // Uji scroll ke atas: Judul ikut tergulung ke atas, menyisakan tombol filter bulat
    await tester.drag(find.byType(Card).first, const Offset(0, -100), warnIfMissed: false);
    await tester.pumpAndSettle();
    // Tombol filter bulat tetap standby dan terlihat tanpa overflow
    expect(find.byKey(const Key('filter_circle_button')), findsOneWidget);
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

  testWidgets('Login screen uses NIM label and no NIM/Nama or NIM/Username', (WidgetTester tester) async {
    await tester.pumpWidget(const TechnoCareApp());
    await tester.pumpAndSettle();

    // Pastikan label input adalah NIM dan bukan NIM / Username atau NIM/Nama
    expect(find.text('NIM'), findsOneWidget);
    expect(find.text('NIM / Username'), findsNothing);
    expect(find.text('nim/nama'), findsNothing);
  });

  testWidgets('Login screen displays distinct error for wrong NIM vs wrong password', (WidgetTester tester) async {
    await tester.pumpWidget(const TechnoCareApp());
    await tester.pumpAndSettle();

    final nimInput = find.widgetWithText(TextFormField, 'NIM');
    final passInput = find.widgetWithText(TextFormField, 'Password');
    final loginBtn = find.widgetWithText(ElevatedButton, 'Login');

    // 1. Tes NIM salah
    await tester.enterText(nimInput, '9999999');
    await tester.enterText(passInput, 'somepassword');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('NIM salah'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // 2. Tes Password salah (NIM benar tapi password keliru)
    await tester.enterText(nimInput, '2411001');
    await tester.enterText(passInput, 'passwordngawur');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.textContaining('Password salah'), findsOneWidget);
  });

  testWidgets('Admin Master Data building & category add, edit, and delete test', (WidgetTester tester) async {
    final repo = FacilityRepository();
    // Test direct repository operations
    expect(repo.buildings.length, 5);
    expect(repo.buildings.contains('Gedung Putih'), isTrue);

    // 1. Tambah Gedung
    final addBldgSuccess = repo.addBuilding('Gedung Lab Terpadu');
    expect(addBldgSuccess, isTrue);
    expect(repo.buildings.contains('Gedung Lab Terpadu'), isTrue);
    expect(repo.buildings.length, 6);

    // 2. Edit Gedung
    final editBldgSuccess = repo.updateBuilding('Gedung Lab Terpadu', 'Gedung Riset & Lab Terpadu');
    expect(editBldgSuccess, isTrue);
    expect(repo.buildings.contains('Gedung Riset & Lab Terpadu'), isTrue);
    expect(repo.buildings.contains('Gedung Lab Terpadu'), isFalse);

    // 3. Hapus Gedung
    final delBldgSuccess = repo.deleteBuilding('Gedung Riset & Lab Terpadu');
    expect(delBldgSuccess, isTrue);
    expect(repo.buildings.contains('Gedung Riset & Lab Terpadu'), isFalse);
    expect(repo.buildings.length, 5);

    // 4. Tambah Kategori
    final initialCatCount = repo.categories.length;
    final addCatSuccess = repo.addCategory(name: 'Lift & Eskalator', icon: Icons.elevator_rounded);
    expect(addCatSuccess, isTrue);
    expect(repo.categories.length, initialCatCount + 1);
    final newCat = repo.categories.firstWhere((c) => c.name == 'Lift & Eskalator');

    // 5. Edit Kategori
    final editCatSuccess = repo.updateCategory(id: newCat.id, newName: 'Lift & Eskalator Kampus');
    expect(editCatSuccess, isTrue);
    expect(repo.categories.any((c) => c.name == 'Lift & Eskalator Kampus'), isTrue);

    // 6. Hapus Kategori
    final delCatSuccess = repo.deleteCategory(newCat.id);
    expect(delCatSuccess, isTrue);
    expect(repo.categories.length, initialCatCount);
  });

  testWidgets('Admin can edit student account and change forgotten password', (WidgetTester tester) async {
    final repo = FacilityRepository();
    final student = repo.students.firstWhere((s) => s.nim == '2411001');
    expect(student.password, '2411001');

    // 1. Admin ganti password langsung (lupa password)
    final changePassOk = repo.setStudentPassword(student.id, 'RahasiaBaru2026');
    expect(changePassOk, isTrue);
    expect(student.password, 'RahasiaBaru2026');

    // Mahasiswa bisa login dengan password baru
    final loginOk = await repo.login('2411001', 'RahasiaBaru2026');
    expect(loginOk, isTrue);
    expect(repo.currentUser?.id, student.id);
    repo.logout();

    // 2. Admin edit profil mahasiswa sekaligus ganti password
    final updateOk = repo.updateStudent(
      id: student.id,
      name: 'Farid Noor Rahman, S.Kom.',
      kelas: 'IFB5J-ALUMNI',
      prodi: 'S1 Informatika',
      newPassword: 'PasswordUpdate123',
    );
    expect(updateOk, isTrue);
    expect(student.name, 'Farid Noor Rahman, S.Kom.');
    expect(student.kelas, 'IFB5J-ALUMNI');
    expect(student.password, 'PasswordUpdate123');

    // 3. Reset password ke default NIM
    final resetOk = repo.resetStudentPassword(student.id);
    expect(resetOk, isTrue);
    expect(student.password, '2411001');
  });

  testWidgets('CampusBackground widget renders asset image and child content cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CampusBackground(
            child: Text('Tes Konten Kampus'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CampusBackground), findsOneWidget);
    expect(find.text('Tes Konten Kampus'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('StudentReportsListScreen expandable circular filter button and inline search test', (WidgetTester tester) async {
    final repo = FacilityRepository();
    repo.loginDetailed('2411001', '2411001');

    await tester.pumpWidget(
      MaterialApp(
        home: StudentReportsListScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    final circleBtn = find.byKey(const Key('filter_circle_button'));
    expect(circleBtn, findsOneWidget);
    expect(find.byKey(const Key('filter_expanded_menu')), findsNothing);

    // 1. Buka menu filter dengan animasi rotasi
    await tester.tap(circleBtn);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter_expanded_menu')), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);

    // 2. Buka pencarian inline dari menu yang memanjang
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    // Ketik kata kunci 'AC'
    await tester.enterText(find.byType(TextField), 'AC');
    await tester.pumpAndSettle();
    expect(find.textContaining('AC sisi barat'), findsWidgets);

    // Kembali dari mode input teks ke tombol aksi filter
    await tester.tap(find.byTooltip('Kembali ke Filter'));
    await tester.pumpAndSettle();
    expect(find.text('AC'), findsOneWidget);

    // 3. Tutup menu filter kembali dengan animasi closing/menyusut ke kiri
    await tester.tap(circleBtn);
    // Di tengah animasi tutup (150ms), menu masih ada dan sedang bertransisi menyusut
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const Key('filter_expanded_menu')), findsOneWidget);
    // Setelah animasi selesai, menu tertutup sempurna
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter_expanded_menu')), findsNothing);
  });

  testWidgets('SplashScreen displays Universitas Mulia logo and transitions with slide & fade', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(
          child: Scaffold(body: Text('Konten Setelah Splash')),
        ),
      ),
    );

    // Saat awal: Logo Universitas Mulia tampil di layar splash putih
    expect(find.text('UNIVERSITAS MULIA'), findsOneWidget);
    expect(find.text('TechnoCare • Monitoring Fasilitas Kampus'), findsOneWidget);

    // Animasi bouncing (di tengah durasi)
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('UNIVERSITAS MULIA'), findsOneWidget);

    // Selesaikan animasi slide up & fade out
    await tester.pumpAndSettle();
    expect(find.text('Konten Setelah Splash'), findsOneWidget);
  });

  testWidgets('StudentReportsListScreen does not have redundant FloatingActionButton Lapor Baru', (WidgetTester tester) async {
    final repo = FacilityRepository();
    repo.loginDetailed('2411001', '2411001');

    await tester.pumpWidget(
      MaterialApp(
        home: StudentReportsListScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Lapor Baru'), findsNothing);
  });

  testWidgets('Login screen uses TextInputType.number for NIM field', (WidgetTester tester) async {
    final repo = FacilityRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(repository: repo),
      ),
    );

    final nimFinder = find.widgetWithText(TextFormField, 'NIM');
    expect(nimFinder, findsOneWidget);
    final textField = tester.widget<TextField>(
      find.descendant(of: nimFinder, matching: find.byType(TextField)),
    );
    expect(textField.keyboardType, TextInputType.number);
  });

  testWidgets('StudentReportsListScreen supports pull to refresh via RefreshIndicator', (WidgetTester tester) async {
    final repo = FacilityRepository();
    repo.loginDetailed('2411001', '2411001');

    await tester.pumpWidget(
      MaterialApp(
        home: StudentReportsListScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('Rating and feedback on completed reports work correctly', (WidgetTester tester) async {
    final repo = FacilityRepository();
    repo.loginDetailed('2411001', '2411001');
    final finishedReport = repo.reports.firstWhere((r) => r.status == ReportStatus.selesai);

    repo.rateReportByStudent(
      reportId: finishedReport.id,
      rating: 5,
      comment: 'Keren, fasilitas AC sudah dingin optimal!',
    );

    expect(finishedReport.rating, 5);
    expect(finishedReport.ratingComment, 'Keren, fasilitas AC sudah dingin optimal!');
  });
}
