import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:techno_care/main.dart';
import 'package:techno_care/models/facility_models.dart';
import 'package:techno_care/screens/admin_students_screen.dart';
import 'package:techno_care/screens/admin_views.dart';
import 'package:techno_care/screens/create_report_dialog.dart';
import 'package:techno_care/screens/login_screen.dart';
import 'package:techno_care/screens/report_detail_screen.dart';
import 'package:techno_care/screens/student_views.dart';
import 'package:techno_care/screens/technician_views.dart';
import 'package:techno_care/widgets/campus_background.dart';
import 'package:techno_care/widgets/photo_picker_sheet.dart';
import 'package:techno_care/widgets/report_ticket_card.dart';
import 'package:techno_care/widgets/splash_screen.dart';

import 'support/fake_facility_database.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') return null;
      return null;
    });
  });

  tearDown(() async {
    PhotoPickerHelper.testPickedResult = null;
  });

  testWidgets('TechnoCare UM Auth & Role navigation smoke test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(TechnoCareApp(repository: fakeRepository()));
    await tester.pumpAndSettle();

    // 1. Verifikasi halaman awal adalah Halaman Login (bukan langsung dashboard)
    expect(find.text('TechnoCare'), findsOneWidget);
    expect(find.text('Monitoring Fasilitas Universitas Mulia'), findsOneWidget);
    expect(find.text('Ingat Login'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // Toggle centang "Ingat Login"
    await tester.tap(find.text('Ingat Login'));
    await tester.pumpAndSettle();

    // Pastikan tidak ada chip demo akun cepat di halaman login
    expect(find.text('Pilih Akun Uji Coba Cepat:'), findsNothing);
    expect(find.byType(ActionChip), findsNothing);

    // 2. Login sebagai Farid (Mahasiswa) via input NIM & Password
    await tester.enterText(find.widgetWithText(TextFormField, 'NIM'), '2411001');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), '2411001');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Verifikasi masuk ke Beranda Mahasiswa
    expect(find.text('Farid Noor Rahman'), findsOneWidget);
    expect(find.text('Laporkan Kerusakan Fasilitas'), findsOneWidget);
    expect(find.text('Transparansi Fasilitas Kampus UM'), findsOneWidget);

    // Buka formulir lapor kerusakan, uji picker foto, lalu buat 1 laporan nyata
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

    // Kirim 1 laporan agar alur laporan & admin tindak lanjut dapat diuji end-to-end
    PhotoPickerHelper.testPickedResult = (sourceName) async => PhotoSourceResult(
          path: 'assets/images/sample_report.jpg',
          paths: const ['assets/images/sample_report.jpg'],
          sourceName: sourceName,
        );
    await tester.tap(pickPhotoBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Lab Jaringan Lt. 2');
    await tester.enterText(find.byType(TextFormField).at(1), 'AC tidak dingin');
    await tester.enterText(find.byType(TextFormField).at(2), 'Hanya keluar angin biasa.');
    await tester.pumpAndSettle();
    final submitSmokeBtn = find.widgetWithText(ElevatedButton, 'Kirim Laporan Kerusakan');
    await tester.ensureVisible(submitSmokeBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitSmokeBtn);
    await tester.pumpAndSettle();
    expect(find.text('Laporan Diterima'), findsOneWidget);
    await tester.tap(find.text('Ke Beranda'));
    await tester.pumpAndSettle();

    // 3. Buka tab Laporan Mahasiswa & Uji Transparansi Laporan Seluruh Mahasiswa
    await tester.tap(find.text('Laporan'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('Laporan Saya'), findsWidgets);
    expect(find.textContaining('Semua Mahasiswa'), findsWidgets);
    expect(find.text('AC tidak dingin'), findsOneWidget);

    // Beralih ke tab "Semua Mahasiswa" (Laporan Diproses, Diperbaiki, Selesai dari seluruh mahasiswa)
    await tester.tap(find.textContaining('Semua Mahasiswa'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Laporan Seluruh Mahasiswa'), findsOneWidget);

    // Uji tombol bulat filter & menu memanjang ke kanan
    final filterCircleBtn = find.byKey(const Key('filter_circle_button'));
    expect(filterCircleBtn, findsOneWidget);
    expect(find.byKey(const Key('filter_expanded_menu')), findsNothing);

    // Ketuk tombol bulat untuk membuka menu filter & pencarian
    await tester.tap(filterCircleBtn);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('filter_expanded_menu')), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);

    // Buka dropdown status dan pilih Diproses
    await tester.tap(find.text('Status'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Semua Status'), findsOneWidget);
    expect(find.text('Diproses'), findsWidgets);
    await tester.tap(find.text('Diproses').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Diproses'), findsWidgets);

    // Buka dropdown gedung dan pilih Gedung Putih
    await tester.ensureVisible(find.text('Gedung'));
    await tester.tap(find.text('Gedung'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Semua Gedung'), findsOneWidget);
    expect(find.text('Gedung Putih'), findsWidgets);
    await tester.tap(find.text('Gedung Putih').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Tombol reset filter muncul dan dapat diklik
    expect(find.byTooltip('Reset Semua Filter'), findsOneWidget);
    await tester.tap(find.byTooltip('Reset Semua Filter'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Verifikasi filter telah direset ke default
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);
    expect(find.byTooltip('Reset Semua Filter'), findsNothing);

    // Tutup menu filter kembali dengan mengetuk tombol bulat
    await tester.tap(filterCircleBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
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

    // 7. Login sebagai Admin Sarpras dengan username 112233 & password 123456
    await tester.enterText(find.widgetWithText(TextFormField, 'NIM'), '112233');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Verifikasi Dashboard Admin
    expect(find.text('Antrian Sarpras UM'), findsOneWidget);
    expect(find.text('Perbarui Status'), findsWidgets);

    // Buka Modal Perbarui Status tiket Dilaporkan (Admin hanya meneruskan ke Diproses tanpa input teknisi/foto)
    await tester.tap(find.text('Perbarui Status').first);
    await tester.pumpAndSettle();
    expect(find.text('Pilih Status Baru'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Masukkan nama teknisi...'), findsNothing);
    expect(find.text('Pilih Foto'), findsNothing);

    await tester.enterText(find.byType(TextFormField).last, 'Unit valid, diteruskan ke tim teknisi.');
    await tester.pumpAndSettle();
    final saveProcessBtn = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Diproses');
    await tester.ensureVisible(saveProcessBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveProcessBtn);
    await tester.pumpAndSettle();
    expect(find.textContaining('berhasil diperbarui ke Diproses'), findsOneWidget);

    expect(find.text('Akun'), findsOneWidget);
    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);

    // Buka tab Akun (Manajemen Mahasiswa & Teknisi oleh Admin)
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Data Mahasiswa'), findsOneWidget);
    expect(find.text('Input Mahasiswa'), findsOneWidget);
    expect(find.text('Total: 1 Mahasiswa'), findsOneWidget);
    expect(find.text('Farid Noor Rahman'), findsOneWidget);
    await tester.tap(find.text('Teknisi (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Akun Teknisi'), findsOneWidget);
    expect(find.text('Total: 1 Teknisi'), findsOneWidget);

    // Buka tab Gedung (Master Data 5 Gedung)
    await tester.tap(find.text('Gedung'));
    await tester.pumpAndSettle();
    expect(find.text('5 Gedung Resmi Universitas Mulia'), findsOneWidget);
    expect(find.text('Gedung Putih'), findsOneWidget);
    expect(find.text('Gedung Chengho'), findsOneWidget);
    expect(find.text('Gedung FEB'), findsOneWidget);
    expect(find.text('Gedung Teknik'), findsOneWidget);
    expect(find.text('Domain Radio'), findsOneWidget);

    // 8. Logout Admin -> Login Teknisi (445566/123456), ambil tugas dengan nama pelaksana lalu perbarui ke Diperbaiki
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Keluar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'NIM'), '445566');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Perbaikan Teknisi'), findsOneWidget);

    await tester.tap(find.text('Ambil Tugas').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Masukkan nama teknisi...'), 'Budi Santoso');
    await tester.enterText(find.byType(TextFormField).last, 'Menuju Lab Jaringan Lt. 2 untuk cek freon.');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Konfirmasi Ambil Tugas'));
    await tester.pumpAndSettle();

    expect(find.text('Diproses'), findsWidgets);
    expect(find.text('Dilaporkan'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perbarui Status').first);
    await tester.pumpAndSettle();
    expect(find.text('Lampirkan Foto Bukti Lapangan'), findsOneWidget);
    final techPickBtn = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(techPickBtn);
    await tester.pumpAndSettle();
    await tester.tap(techPickBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil dari Kamera'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Freon diisi ulang dan AC dingin.');
    await tester.pumpAndSettle();
    final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Diperbaiki');
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    expect(find.textContaining('berhasil diperbarui ke Diperbaiki'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('Responsive ultra-compact 320px viewport zero overflow test', (WidgetTester tester) async {
    // Ultra-compact 320x568 (iPhone SE 1st gen)
    tester.view.physicalSize = const Size(320 * 2, 568 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(TechnoCareApp(repository: fakeRepository()));
    await tester.pumpAndSettle();

    // Login screen di 320px
    expect(find.text('TechnoCare'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // Login di 320px menggunakan input NIM & Password
    await tester.enterText(find.widgetWithText(TextFormField, 'NIM'), '2411001');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), '2411001');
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
    await tester.drag(find.byType(RefreshIndicator), const Offset(0, -100), warnIfMissed: false);
    await tester.pumpAndSettle();
    // Tombol filter bulat tetap standby dan terlihat tanpa overflow
    expect(find.byKey(const Key('filter_circle_button')), findsOneWidget);
    expect(find.textContaining('Laporan Saya'), findsWidgets);
    expect(find.textContaining('Semua Mahasiswa'), findsWidgets);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('CreateReportScreen resets form upon successful submission', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    await tester.pumpWidget(
      MaterialApp(
        home: CreateReportScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lampirkan Foto Kerusakan'), findsOneWidget);
    expect(find.text('Wajib lampirkan minimal 1 foto (Maks. 5)'), findsOneWidget);

    // Isi formulir termasuk wajib foto
    PhotoPickerHelper.testPickedResult = (sourceName) async => PhotoSourceResult(
          path: 'assets/images/sample_report.jpg',
          paths: const ['assets/images/sample_report.jpg'],
          sourceName: sourceName,
        );
    final roomField = find.byType(TextFormField).at(0);
    final titleField = find.byType(TextFormField).at(1);
    final descField = find.byType(TextFormField).at(2);

    await tester.enterText(roomField, 'Ruang C-302');
    await tester.enterText(titleField, 'Kipas Angin Rusak');
    await tester.enterText(descField, 'Kipas angin mengeluarkan asap.');
    final resetPickBtn = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(resetPickBtn);
    await tester.pumpAndSettle();
    await tester.tap(resetPickBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari Galeri'));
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
    await tester.pumpWidget(TechnoCareApp(repository: fakeRepository()));
    await tester.pumpAndSettle();

    // Pastikan label input adalah NIM dan bukan NIM / Username atau NIM/Nama
    expect(find.text('NIM'), findsOneWidget);
    expect(find.text('NIM / Username'), findsNothing);
    expect(find.text('nim/nama'), findsNothing);
  });

  testWidgets('Login screen shows non-enumerating error and rate limits repeated failures', (WidgetTester tester) async {
    await tester.pumpWidget(TechnoCareApp(repository: fakeRepository()));
    await tester.pumpAndSettle();

    final nimInput = find.widgetWithText(TextFormField, 'NIM');
    final passInput = find.widgetWithText(TextFormField, 'Password');
    final loginBtn = find.widgetWithText(ElevatedButton, 'Login');

    // 1. Tes NIM salah -> pesan generik (anti enumerasi)
    await tester.enterText(nimInput, '9999999');
    await tester.enterText(passInput, 'somepassword');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('NIM atau password salah'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // 2. Tes Password salah -> pesan tetap generik, lalu ke-5 memicu lockout
    await tester.enterText(nimInput, '2411001');
    await tester.enterText(passInput, 'passwordngawur');
    for (int i = 0; i < 4; i++) {
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn, warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Terlalu banyak percobaan gagal'), findsOneWidget);
  });

  testWidgets('Admin Master Data building & category add, edit, and delete test', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('112233', '123456');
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
    final server = FakeServer();
    final repo = fakeRepository(server);
    await repo.login('112233', '123456');
    final student = repo.students.firstWhere((s) => s.nim == '2411001');

    // 1. Admin ganti password langsung (lupa password), dikirim ke server Auth
    final changePassOk = repo.setStudentPassword(student.id, 'RahasiaBaru2026');
    expect(changePassOk, isTrue);
    await repo.flushDatabase();
    expect(server.passwords['2411001'], 'RahasiaBaru2026');

    // Mahasiswa bisa login dengan password baru
    repo.logout();
    final loginOk = await repo.login('2411001', 'RahasiaBaru2026');
    expect(loginOk, isTrue);
    expect(repo.currentUser?.id, student.id);
    repo.logout();

    // 2. Admin edit profil mahasiswa sekaligus ganti password
    await repo.login('112233', '123456');
    final updateOk = repo.updateStudent(
      id: student.id,
      name: 'Farid Noor Rahman, S.Kom.',
      prodi: 'S1 Sistem Informasi',
      newPassword: 'PasswordUpdate123',
    );
    expect(updateOk, isTrue);
    expect(student.name, 'Farid Noor Rahman, S.Kom.');
    expect(student.prodi, 'S1 Sistem Informasi');
    await repo.flushDatabase();
    expect(server.passwords['2411001'], 'PasswordUpdate123');
    expect(server.users.firstWhere((u) => u.id == student.id).name, 'Farid Noor Rahman, S.Kom.');

    // 3. Reset password ke default NIM
    final resetOk = repo.resetStudentPassword(student.id);
    expect(resetOk, isTrue);
    await repo.flushDatabase();
    expect(server.passwords['2411001'], '2411001');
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
    final repo = fakeRepository();
    await repo.loginDetailed('2411001', '2411001');
    await repo.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Chengho',
      room: 'Lab Jaringan Lt. 2',
      title: 'AC sisi barat tidak dingin',
      description: 'AC mengeluarkan angin biasa.',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StudentReportsListScreen(repository: repo),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    final circleBtn = find.byKey(const Key('filter_circle_button'));
    expect(circleBtn, findsOneWidget);
    expect(find.byKey(const Key('filter_expanded_menu')), findsNothing);

    // 1. Buka menu filter dengan animasi rotasi
    await tester.tap(circleBtn);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('filter_expanded_menu')), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);

    // 2. Buka pencarian inline dari menu yang memanjang
    await tester.tap(find.text('Cari'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(TextField), findsOneWidget);

    // Ketik kata kunci 'AC'
    await tester.enterText(find.byType(TextField), 'AC');
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('AC sisi barat'), findsWidgets);

    // Kembali dari mode input teks ke tombol aksi filter
    await tester.tap(find.byTooltip('Kembali ke Filter'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('AC'), findsOneWidget);

    // 3. Tutup menu filter kembali dengan animasi closing/menyusut ke kiri
    await tester.tap(circleBtn);
    // Di tengah animasi tutup (150ms), menu masih ada dan sedang bertransisi menyusut
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const Key('filter_expanded_menu')), findsOneWidget);
    // Setelah animasi selesai, menu tertutup sempurna
    await tester.pump(const Duration(milliseconds: 350));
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
    final repo = fakeRepository();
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
    final repo = fakeRepository();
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
    final repo = fakeRepository();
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
    final repo = fakeRepository();
    await repo.loginDetailed('2411001', '2411001');
    final createdReport = await repo.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Putih',
      room: 'Ruang 201',
      title: 'AC mati',
      description: 'Tidak menyala.',
    );
    repo.logout();
    await repo.login('112233', '123456');
    repo.updateReportStatus(
      reportId: createdReport.id,
      nextStatus: ReportStatus.diproses,
      note: 'Diteruskan ke teknisi.',
    );
    repo.logout();
    await repo.login('445566', '123456');
    repo.updateReportStatus(
      reportId: createdReport.id,
      nextStatus: ReportStatus.diperbaiki,
      note: 'Perbaikan fisik selesai.',
      assignedTechnician: 'Teknisi Uji',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.updateReportStatus(
      reportId: createdReport.id,
      nextStatus: ReportStatus.selesai,
      note: 'Perbaikan selesai.',
      assignedTechnician: 'Teknisi Uji',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.logout();
    await repo.login('2411001', '2411001');

    repo.rateReportByStudent(
      reportId: createdReport.id,
      rating: 5,
      comment: 'Keren, fasilitas AC sudah dingin optimal!',
    );

    expect(createdReport.rating, 5);
    expect(createdReport.ratingComment, 'Keren, fasilitas AC sudah dingin optimal!');
  });

  testWidgets('Repository starts clean with 2411001, 112233, and 445566 accounts and no dummy reports', (WidgetTester tester) async {
    final repo = fakeRepository();
    // Sebelum login tidak ada data apa pun di memori (semua dari server setelah login)
    expect(repo.reports, isEmpty);
    expect(repo.notifications, isEmpty);
    expect(repo.allUsers, isEmpty);
    expect(await repo.login('2411001', '2411001'), isTrue);
    expect(repo.allUsers.length, 3);
    expect(repo.reports, isEmpty);
    repo.logout();
    expect(await repo.login('112233', '123456'), isTrue);
    repo.logout();
    expect(await repo.login('445566', '123456'), isTrue);
    repo.logout();
    expect(await repo.login('admin', '123456'), isFalse);
    expect(await repo.login('112233', 'admin'), isFalse);
    expect(await repo.login('2411003', '2411003'), isFalse);
  });

  testWidgets('CreateReportScreen StyledDropdownFormField opens and updates building selection cleanly', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    await tester.pumpWidget(
      MaterialApp(
        home: CreateReportScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    // Awalnya Gedung Putih terpilih
    expect(find.text('Gedung Putih'), findsOneWidget);

    // Ketuk dropdown Gedung Kampus untuk membuka menu popup
    await tester.tap(find.text('Gedung Putih'));
    await tester.pumpAndSettle();

    // Pastikan seluruh opsi gedung tampil di menu
    expect(find.text('Gedung Chengho'), findsOneWidget);
    expect(find.text('Gedung Teknik'), findsOneWidget);
    expect(find.text('Domain Radio'), findsOneWidget);

    // Pilih Gedung Teknik
    await tester.tap(find.text('Gedung Teknik'));
    await tester.pumpAndSettle();

    expect(find.text('Gedung Teknik'), findsOneWidget);
  });

  testWidgets('AdminStudentsScreen add student form hides kelas and lists all 12 S1 prodi', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('112233', '123456');
    await tester.pumpWidget(
      MaterialApp(
        home: AdminStudentsScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    // Pastikan kartu mahasiswa tidak menampilkan Kelas
    expect(find.textContaining('Kelas'), findsNothing);

    // Buka dialog Tambah Mahasiswa Baru
    await tester.tap(find.text('Input Mahasiswa'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Mahasiswa Baru'), findsOneWidget);
    expect(find.text('Kelas Mahasiswa'), findsNothing);

    // Buka dropdown Program Studi dan pilih salah satu prodi baru
    await tester.tap(find.text('S1 Informatika').last);
    await tester.pumpAndSettle();

    expect(find.text('S1 Desain Komunikasi Visual'), findsOneWidget);
    expect(find.text('S1 Farmasi'), findsOneWidget);
    expect(find.text('S1 PG-PAUD'), findsOneWidget);
    expect(find.text('S1 Hukum'), findsOneWidget);
    expect(find.text('S1 Teknik Industri'), findsOneWidget);
    expect(find.text('S1 Teknik Sipil'), findsOneWidget);
    await tester.ensureVisible(find.text('S1 Teknologi Pangan dan Hasil Pertanian'));
    await tester.tap(find.text('S1 Teknologi Pangan dan Hasil Pertanian'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama Lengkap'), 'Dewi Lestari');
    await tester.enterText(find.widgetWithText(TextFormField, 'NIM Mahasiswa'), '2411088');
    await tester.tap(find.text('Tambah Mahasiswa'));
    await tester.pumpAndSettle();

    expect(find.text('Dewi Lestari'), findsOneWidget);
    expect(find.text('S1 Teknologi Pangan dan Hasil Pertanian'), findsOneWidget);
  });

  testWidgets('AdminStatsScreen renders interactive bar charts for status, category, and building at 320px and 390px', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320 * 2, 640 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    final r1 = await repo.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Putih',
      room: 'B-201',
      title: 'AC bocor',
      description: 'Menetes di ruang kelas.',
    );
    final r2 = await repo.createReport(
      categoryId: 'cat_net',
      categoryName: 'Jaringan Wi-Fi & Internet',
      building: 'Gedung Teknik',
      room: 'Lab IoT',
      title: 'Wi-Fi putus',
      description: 'Tidak ada koneksi.',
    );
    repo.logout();
    await repo.login('112233', '123456');
    repo.updateReportStatus(
      reportId: r1.id,
      nextStatus: ReportStatus.diproses,
      note: 'Diteruskan.',
    );
    repo.updateReportStatus(
      reportId: r2.id,
      nextStatus: ReportStatus.diproses,
      note: 'Sedang dicek.',
    );
    repo.logout();
    await repo.login('445566', '123456');
    repo.claimReportByTechnician(
      reportId: r2.id,
      technicianName: 'Teknisi B',
      note: 'Pengecekan router.',
    );
    repo.updateReportStatus(
      reportId: r1.id,
      nextStatus: ReportStatus.diperbaiki,
      note: 'Pengecekan fisik beres.',
      assignedTechnician: 'Teknisi A',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.updateReportStatus(
      reportId: r1.id,
      nextStatus: ReportStatus.selesai,
      note: 'Sudah beres.',
      assignedTechnician: 'Teknisi A',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.logout();
    await repo.login('112233', '123456');

    await tester.pumpWidget(
      MaterialApp(
        home: AdminStatsScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Operasional Sarpras'), findsOneWidget);
    expect(find.text('Diagram Status Penanganan'), findsOneWidget);
    expect(find.text('Diagram Kategori Fasilitas'), findsOneWidget);
    expect(find.text('Sebaran Beban Kerusakan per Gedung'), findsOneWidget);
    expect(find.text('Terbanyak'), findsOneWidget);

    // Uji interaksi ketuk batang status & filter kategori terisi
    final diprosesBar = find.text('Diproses').first;
    await tester.ensureVisible(diprosesBar);
    await tester.pumpAndSettle();
    await tester.tap(diprosesBar);
    await tester.pumpAndSettle();
    expect(find.textContaining('Diproses: 1 dari 2 tiket (50%)'), findsOneWidget);

    final filterChip = find.widgetWithText(FilterChip, 'Semua');
    await tester.ensureVisible(filterChip);
    await tester.pumpAndSettle();
    await tester.tap(filterChip);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip, 'Terisi'), findsOneWidget);

    // Uji salin rekap CSV
    final csvBtn = find.widgetWithText(ElevatedButton, 'Salin Rekap Laporan (.CSV)');
    await tester.ensureVisible(csvBtn);
    await tester.pumpAndSettle();
    await tester.tap(csvBtn);
    await tester.pumpAndSettle();
    expect(find.text('Rekap CSV (2 laporan) disalin ke clipboard.'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('AdminDashboardScreen uses expandable circular filter bar matching student role', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    await repo.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Putih',
      room: 'B-101',
      title: 'AC ruang B-101 mati',
      description: 'Tidak dingin.',
    );
    repo.logout();
    await repo.login('112233', '123456');

    await tester.pumpWidget(
      MaterialApp(
        home: AdminDashboardScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    final circleBtn = find.byKey(const Key('filter_circle_button'));
    expect(circleBtn, findsOneWidget);
    expect(find.byKey(const Key('filter_expanded_menu')), findsNothing);

    await tester.tap(circleBtn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter_expanded_menu')), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);
    expect(find.text('Gedung'), findsOneWidget);
    expect(find.text('Urgensi'), findsNothing);

    // Uji pencarian inline di admin
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'B-101');
    await tester.pumpAndSettle();
    expect(find.text('AC ruang B-101 mati'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali ke Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset Semua Filter'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Reset Semua Filter'), findsNothing);
  });

  testWidgets('Regression B & C: AdminStudents menu has zero overflow, proofPhotos not duplicated, closed tickets locked, and StudentHome ignores rejected', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('112233', '123456');
    await repo.addStudent(name: 'Budi', nim: '2411002', prodi: 'S1 Informatika');
    // deleteStudent tidak boleh menghapus admin, updateCategory tolak duplikat
    repo.deleteStudent('u_admin');
    expect(repo.allUsers.any((u) => u.id == 'u_admin'), isTrue);
    expect(repo.updateCategory(id: repo.categories[1].id, newName: repo.categories[0].name), isFalse);
    repo.logout();

    await repo.login('2411001', '2411001');
    final r1 = await repo.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Putih',
      room: 'B-201',
      title: 'AC Mati',
      description: 'Rusak.',
    );
    final rRejected = await repo.createReport(
      categoryId: 'cat_net',
      categoryName: 'Jaringan Wi-Fi & Internet',
      building: 'Gedung FEB',
      room: 'F-101',
      title: 'Wi-Fi lambat',
      description: 'Lambat.',
    );
    // Pelapor asli & voter ganda tidak bisa menambah dukungan meTooCount
    expect(repo.supportExistingReport(r1.id), isFalse);
    repo.logout();

    await repo.login('2411002', '2411002');
    expect(repo.supportExistingReport(r1.id), isTrue);
    expect(repo.supportExistingReport(r1.id), isFalse);
    expect(r1.meTooCount, 2);
    repo.logout();

    await repo.login('112233', '123456');
    repo.updateReportStatus(
      reportId: r1.id,
      nextStatus: ReportStatus.diproses,
      note: 'Diteruskan ke teknisi.',
    );
    repo.updateReportStatus(
      reportId: rRejected.id,
      nextStatus: ReportStatus.ditolak,
      note: 'Ditolak.',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.logout();
    await repo.login('445566', '123456');
    repo.updateReportStatus(
      reportId: r1.id,
      nextStatus: ReportStatus.diperbaiki,
      note: 'Sudah diperbaiki',
      assignedTechnician: 'Teknisi A',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.logout();

    // 1. AdminStudentsScreen PopupMenu opens with zero RenderFlex overflow
    await repo.login('112233', '123456');
    await tester.pumpWidget(MaterialApp(home: AdminStudentsScreen(repository: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    expect(find.text('Ganti Password (Lupa)'), findsOneWidget);
    await tester.tap(find.text('Edit Akun & Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    // 2. AdminDashboardScreen memantau tiket Diperbaiki; TechnicianDashboardScreen: diperbaiki -> selesai tidak menduplikasi proofPhoto
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: AdminDashboardScreen(repository: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diperbaiki').first);
    await tester.pumpAndSettle();
    expect(find.text('Perbarui Status'), findsNothing);
    expect(find.text('Lihat Detail Tiket'), findsOneWidget);
    repo.logout();

    await repo.login('445566', '123456');
    PhotoPickerHelper.testPickedResult = (sourceName) async => PhotoSourceResult(
          path: 'assets/images/sample_report.jpg',
          paths: const ['assets/images/sample_report.jpg'],
          sourceName: sourceName,
        );
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: TechnicianDashboardScreen(repository: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diperbaiki').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perbarui Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Pilih Foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil dari Kamera'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Sudah diverifikasi tuntas.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Pembaruan Status ke Selesai'));
    await tester.pumpAndSettle();
    expect(r1.proofPhotos, ['assets/images/sample_report.jpg']);
    expect(find.text('Perbarui Status'), findsNothing);
    expect(find.text('Lihat Detail (Menunggu Konfirmasi)'), findsOneWidget);

    // 3. StudentHomeScreen ignores rejected reports in active count
    repo.logout();
    await repo.login('2411001', '2411001');
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Scaffold(body: StudentHomeScreen(repository: repo, onNavigateToTab: (_) {})),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('sedang diproses'), findsNothing);

    // 4. CreateReportScreen reacts to Master Data changes & ReportDetailScreen handles missing ID safely
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: CreateReportScreen(repository: repo)));
    await tester.pumpAndSettle();
    repo.logout();
    await repo.login('112233', '123456');
    repo.addBuilding('Gedung Inovasi Baru');
    repo.logout();
    await repo.login('2411001', '2411001');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gedung Putih'));
    await tester.pumpAndSettle();
    expect(find.text('Gedung Inovasi Baru'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: ReportDetailScreen(reportId: 'missing_id', repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Laporan Tidak Ditemukan'), findsOneWidget);
  });

  testWidgets('Security & OS Notification: RBAC/IDOR enforced, CSV sanitized, and OS notifications dispatched on the recipient device', (WidgetTester tester) async {
    String? copiedCsv;
    final List<Map<String, dynamic>> osNotifs = [];
    const osNotifChannel = MethodChannel('techno_care/notifications');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedCsv = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(osNotifChannel, (call) async {
      if (call.method == 'showNotification') {
        osNotifs.add(Map<String, dynamic>.from(call.arguments as Map));
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(osNotifChannel, null);
    });

    final server = FakeServer()..realtime = true;
    final repo = fakeRepository(server);
    await repo.login('112233', '123456');
    expect(await repo.addStudent(name: 'Budi', nim: '2411002', prodi: 'S1 Informatika'), isTrue);
    repo.logout();

    // HP kedua: admin tetap login dan menerima perubahan lewat Realtime
    final adminDevice = fakeRepository(server);
    await adminDevice.login('112233', '123456');

    // 1. Ingat login tidak menyimpan password plaintext di SharedPreferences
    await repo.login('2411001', '2411001', rememberLogin: true);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cc_saved_username'), '2411001');
    expect(prefs.getString('cc_saved_password'), isNull);

    // 2. Mahasiswa A buat laporan berisi payload formula CSV -> notif OS muncul di HP admin, bukan di HP pelapor
    final report = await repo.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Putih',
      room: 'B-201',
      title: '=HYPERLINK("http://evil.test","Klik")',
      description: 'AC mati.',
    );
    await repo.flushDatabase();
    await tester.pump(const Duration(milliseconds: 500));
    await adminDevice.flushDatabase();
    await tester.pump();
    expect(adminDevice.reports.map((r) => r.id), contains(report.id));
    expect(osNotifs.length, 1);
    expect(osNotifs.last['title'], 'Laporan Baru ${report.code}');
    expect(osNotifs.last['recipientScope'], 'admin');
    await adminDevice.closeDatabase();

    // RBAC: Mahasiswa A tidak boleh menjalankan operasi Admin
    expect(repo.addBuilding('Gedung Ilegal'), isFalse);
    expect(
      repo.updateReportStatus(reportId: report.id, nextStatus: ReportStatus.diproses, note: 'Ilegal'),
      isFalse,
    );
    repo.logout();

    // 3. Login Admin di MainPortalScreen -> tidak ada banner pop-up mengambang di dalam app
    await repo.login('112233', '123456');
    await tester.pumpWidget(MaterialApp(home: MainPortalScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('Lihat'), findsNothing);

    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: AdminStatsScreen(repository: repo)));
    await tester.pumpAndSettle();
    final csvBtn = find.widgetWithText(ElevatedButton, 'Salin Rekap Laporan (.CSV)');
    await tester.ensureVisible(csvBtn);
    await tester.pumpAndSettle();
    await tester.tap(csvBtn);
    await tester.pumpAndSettle();
    expect(copiedCsv, contains('"\'=HYPERLINK(""http://evil.test"",""Klik"")"'));

    // Admin teruskan Dilaporkan -> Diproses, lalu RBAC blokir Admin untuk langsung Diperbaiki; Teknisi yang menyelesaikan ke Diperbaiki
    expect(
      repo.updateReportStatus(
        reportId: report.id,
        nextStatus: ReportStatus.diproses,
        note: 'Diteruskan ke tim teknisi.',
      ),
      isTrue,
    );
    expect(
      repo.updateReportStatus(
        reportId: report.id,
        nextStatus: ReportStatus.diperbaiki,
        note: 'Bypass admin.',
      ),
      isFalse,
    );
    repo.logout();
    await repo.login('445566', '123456');
    expect(
      repo.updateReportStatus(
        reportId: report.id,
        nextStatus: ReportStatus.diperbaiki,
        note: 'Unit sudah diperbaiki teknisi.',
        assignedTechnician: 'Teknisi Listrik',
        proofPhotoUrl: 'assets/images/sample_report.jpg',
      ),
      isTrue,
    );
    await repo.flushDatabase();
    await tester.pump(const Duration(milliseconds: 500));
    // Notif untuk mahasiswa tidak dimunculkan di HP teknisi
    expect(osNotifs.where((n) => n['recipientScope'] == 'nim:2411001'), isEmpty);
    repo.logout();

    // 4. Mahasiswa B (bukan pelapor) TIDAK melihat notif & TIDAK bisa menutup tiket Mahasiswa A
    await repo.login('2411002', '2411002');
    expect(repo.notifications, isEmpty);
    expect(
      repo.completeReportByStudent(reportId: report.id, rating: 1, comment: 'IDOR'),
      isFalse,
    );
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: ReportDetailScreen(reportId: report.id, repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Selesai'), findsNothing);
    expect(find.text('Buka Kembali'), findsNothing);
    repo.logout();

    // 5. Mahasiswa A memiliki 2 notifikasi (Diproses dari Admin + Diperbaiki dari Teknisi) & MainPortalScreen bersih
    await repo.login('2411001', '2411001');
    expect(repo.notifications.length, 2);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: MainPortalScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lihat'), findsNothing);
  });

  testWidgets('ReportTicketCard lightning circle progress stepper states and dash animation', (WidgetTester tester) async {
    Widget buildCard(
      ReportStatus status, {
      bool isStudentConfirmed = false,
      bool disableAnimations = false,
    }) {
      final report = FacilityReport(
        id: 'r_step_${status.name}',
        code: 'LP-2026-0099',
        reporterName: 'Farid Noor Rahman',
        reporterNim: '2411001',
        categoryId: 'cat_furn',
        categoryName: 'Furnitur, Kursi & Meja',
        building: 'Gedung Putih',
        room: 'Ruang A201',
        title: 'Kursi patah',
        description: 'meja pada kursi patah',
        status: status,
        isStudentConfirmed: isStudentConfirmed,
        createdAt: DateTime(2026, 11, 29),
        updatedAt: DateTime(2026, 11, 29),
        timeline: const [],
      );
      return MediaQuery(
        data: MediaQueryData(
          size: const Size(320, 640),
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: ReportTicketCard(
                  report: report,
                  categoryIcon: Icons.chair_outlined,
                  categoryColor: const Color(0xFFB45309),
                  timeLabel: '29/11/2026',
                  showProgressStepper: true,
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 1. Tahap 1 Dilaporkan: CustomPaint + lightning dash animates across frames
    await tester.pumpWidget(buildCard(ReportStatus.dilaporkan));
    await tester.pump();
    final painterFinder = find.byKey(const Key('lightning_progress_painter'));
    expect(painterFinder, findsOneWidget);
    final initialPaint = tester.widget<CustomPaint>(painterFinder);
    final p1 = initialPaint.painter! as TicketLightningProgressPainter;
    expect(p1.activeIndex, 1);
    expect(p1.isCompleted, isFalse);
    expect(p1.stageColors, [
      ReportStatus.dilaporkan.color,
      ReportStatus.diproses.color,
      ReportStatus.diperbaiki.color,
      ReportStatus.selesai.color,
    ]);
    final phaseBefore = p1.dashPhase;

    await tester.pump(const Duration(milliseconds: 300));
    final movedPaint = tester.widget<CustomPaint>(painterFinder);
    final p1After = movedPaint.painter! as TicketLightningProgressPainter;
    expect(p1After.dashPhase, isNot(equals(phaseBefore)));

    // 2. Tahap 4 Selesai menunggu konfirmasi vs Tuntas
    await tester.pumpWidget(buildCard(ReportStatus.selesai, isStudentConfirmed: false));
    await tester.pumpAndSettle();
    final pendingDonePaint = tester.widget<CustomPaint>(painterFinder);
    expect((pendingDonePaint.painter! as TicketLightningProgressPainter).isCompleted, isFalse);
    expect(find.text('Menunggu Konfirmasi'), findsOneWidget);

    await tester.pumpWidget(buildCard(ReportStatus.selesai, isStudentConfirmed: true));
    await tester.pumpAndSettle();
    final donePaint = tester.widget<CustomPaint>(painterFinder);
    final pDone = donePaint.painter! as TicketLightningProgressPainter;
    expect(pDone.activeIndex, 4);
    expect(pDone.isCompleted, isTrue);
    expect(find.text('Tuntas'), findsOneWidget);

    // 3. Reduce Motion (disableAnimations: true): tidak terus memompa frame
    await tester.pumpWidget(buildCard(ReportStatus.diproses, disableAnimations: true));
    await tester.pumpAndSettle();
    final rmPaint = tester.widget<CustomPaint>(painterFinder);
    final pRm = rmPaint.painter! as TicketLightningProgressPainter;
    expect(pRm.activeIndex, 2);

    // 4. Status Ditolak: tetap menampilkan badge Ditolak Sarpras tanpa stepper lingkaran
    await tester.pumpWidget(buildCard(ReportStatus.ditolak));
    await tester.pumpAndSettle();
    expect(painterFinder, findsNothing);
    expect(find.text('Ditolak Sarpras'), findsOneWidget);
  });

  testWidgets('CreateReportScreen requires photo and preserves entered fields on invalid submit', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    PhotoPickerHelper.testPickedResult = (sourceName) async => PhotoSourceResult(
          path: 'assets/images/sample_report.jpg',
          paths: const ['assets/images/sample_report.jpg'],
          sourceName: sourceName,
        );

    await tester.pumpWidget(MaterialApp(home: CreateReportScreen(repository: repo)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Ruang B-101');
    await tester.enterText(find.byType(TextFormField).at(1), 'Lampu Padam');
    await tester.enterText(find.byType(TextFormField).at(2), 'Dua lampu ruang mati total.');
    await tester.pumpAndSettle();

    final submitBtn = find.widgetWithText(ElevatedButton, 'Kirim Laporan Kerusakan');
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Minimal 1 foto kerusakan wajib dilampirkan'), findsOneWidget);
    expect(find.text('Laporan Diterima'), findsNothing);
    expect(find.text('Ruang B-101'), findsOneWidget);
    expect(find.text('Lampu Padam'), findsOneWidget);

    final pickBtn = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(pickBtn);
    await tester.pumpAndSettle();
    await tester.tap(pickBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Laporan Diterima'), findsOneWidget);
    expect(repo.reports.first.photos, ['assets/images/sample_report.jpg']);
  });

  testWidgets('Admin status modal requires all fields (no photo for Diproses, photo required for Diperbaiki/Selesai/Ditolak)', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    final r1 = await repo.createReport(
      categoryId: 'cat_elec',
      categoryName: 'Kelistrikan & Lampu',
      building: 'Gedung Putih',
      room: 'Ruang 204',
      title: 'Stopkontak rusak',
      description: 'Terbakar ringan.',
      photos: ['assets/images/sample_report.jpg'],
    );
    final r2 = await repo.createReport(
      categoryId: 'cat_furn',
      categoryName: 'Furnitur, Kursi & Meja',
      building: 'Gedung FEB',
      room: 'Ruang 101',
      title: 'Meja goyang',
      description: 'Baut meja lepas.',
      photos: ['assets/images/sample_report.jpg'],
    );
    repo.logout();
    await repo.login('112233', '123456');

    PhotoPickerHelper.testPickedResult = (sourceName) async => PhotoSourceResult(
          path: 'assets/images/sample_report.jpg',
          paths: const ['assets/images/sample_report.jpg'],
          sourceName: sourceName,
        );

    // 1. Uji Admin meneruskan Diproses pada r1 (wajib catatan disposisi, TANPA nama teknisi & foto)
    await tester.pumpWidget(MaterialApp(home: ReportDetailScreen(reportId: r1.id, repository: repo)));
    await tester.pumpAndSettle();
    final adminUpdateBtn = find.text('Perbarui Status Laporan (Admin Sarpras)');
    await tester.ensureVisible(adminUpdateBtn);
    await tester.pumpAndSettle();
    await tester.tap(adminUpdateBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('(Opsional)'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'Masukkan nama teknisi...'), findsNothing);
    expect(find.text('Pilih Foto'), findsNothing);

    final saveDiprosesBtn = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Diproses');
    await tester.ensureVisible(saveDiprosesBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveDiprosesBtn);
    await tester.pumpAndSettle();
    expect(find.text('Catatan tindak lanjut wajib diisi'), findsOneWidget);
    expect(r1.status, ReportStatus.dilaporkan);

    await tester.enterText(find.byType(TextFormField).last, 'Laporan valid, diteruskan ke teknisi.');
    await tester.ensureVisible(saveDiprosesBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveDiprosesBtn);
    await tester.pumpAndSettle();
    expect(r1.status, ReportStatus.diproses);
    repo.logout();

    // 2. Uji Teknisi klaim + transisi Diperbaiki pada r1 (wajib nama teknisi, catatan & foto)
    await repo.login('445566', '123456');
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: ReportDetailScreen(reportId: r1.id, repository: repo)));
    await tester.pumpAndSettle();
    final claimDetailBtn = find.text('Ambil Tugas & Tentukan Teknisi');
    await tester.ensureVisible(claimDetailBtn);
    await tester.pumpAndSettle();
    await tester.tap(claimDetailBtn);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Masukkan nama teknisi...'), 'Pak Budi');
    await tester.enterText(find.byType(TextFormField).last, 'Sedang inspeksi stopkontak.');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Konfirmasi Ambil Tugas'));
    await tester.pumpAndSettle();

    final techUpdateBtn = find.text('Perbarui Progres Perbaikan (Teknisi)');
    await tester.ensureVisible(techUpdateBtn);
    await tester.pumpAndSettle();
    await tester.tap(techUpdateBtn);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Diperbaiki'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Selesai'), findsNothing);
    expect(find.text('Pilih Foto'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'Stopkontak sudah diganti.');
    final saveDiperbaikiBtn = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Diperbaiki');
    await tester.ensureVisible(saveDiperbaikiBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveDiperbaikiBtn);
    await tester.pumpAndSettle();
    expect(find.text('Foto bukti wajib dilampirkan'), findsOneWidget);
    expect(r1.status, ReportStatus.diproses);

    final pickBtn2 = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(pickBtn2);
    await tester.pumpAndSettle();
    await tester.tap(pickBtn2);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil dari Kamera'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(saveDiperbaikiBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveDiperbaikiBtn);
    await tester.pumpAndSettle();
    expect(r1.status, ReportStatus.diperbaiki);

    // 3. Uji Teknisi transisi Selesai pada r1 (tidak bisa kembali ke Diproses, foto TIDAK terisi otomatis)
    await tester.ensureVisible(techUpdateBtn);
    await tester.pumpAndSettle();
    await tester.tap(techUpdateBtn);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Selesai'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Diproses'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'Diperbaiki'), findsNothing);
    expect(find.text('Pilih Foto'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'Pengujian beban selesai dan aman.');
    final saveSelesaiBtn = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Selesai');
    await tester.ensureVisible(saveSelesaiBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveSelesaiBtn);
    await tester.pumpAndSettle();
    expect(find.text('Foto bukti wajib dilampirkan'), findsOneWidget);
    expect(r1.status, ReportStatus.diperbaiki);

    final pickBtn3 = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(pickBtn3);
    await tester.pumpAndSettle();
    await tester.tap(pickBtn3);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(saveSelesaiBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveSelesaiBtn);
    await tester.pumpAndSettle();
    expect(r1.status, ReportStatus.selesai);
    repo.logout();

    // 4. Uji Admin transisi Ditolak pada r2 (wajib alasan penolakan, TANPA melampirkan foto)
    await repo.login('112233', '123456');
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: ReportDetailScreen(reportId: r2.id, repository: repo)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(adminUpdateBtn);
    await tester.pumpAndSettle();
    await tester.tap(adminUpdateBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Ditolak'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Foto'), findsNothing);
    final saveDitolakBtn = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Ditolak');
    await tester.ensureVisible(saveDitolakBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveDitolakBtn);
    await tester.pumpAndSettle();
    expect(find.text('Catatan tindak lanjut wajib diisi'), findsOneWidget);
    expect(r2.status, ReportStatus.dilaporkan);

    await tester.enterText(find.byType(TextFormField).last, 'Inventaris milik organisasi eksternal.');
    await tester.ensureVisible(saveDitolakBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveDitolakBtn);
    await tester.pumpAndSettle();
    expect(r2.status, ReportStatus.ditolak);
    expect(r2.proofPhotos, isEmpty);
  });

  testWidgets('Stage 4/4 student confirmation gates true completion and supports reopen', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    final report = await repo.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Putih',
      room: 'Ruang 301',
      title: 'AC bocor',
      description: 'Menetes di meja dosen.',
      photos: ['assets/images/sample_report.jpg'],
    );
    repo.logout();

    await repo.login('112233', '123456');
    repo.updateReportStatus(
      reportId: report.id,
      nextStatus: ReportStatus.diproses,
      note: 'Diteruskan ke teknisi.',
    );
    repo.logout();

    await repo.login('445566', '123456');
    repo.updateReportStatus(
      reportId: report.id,
      nextStatus: ReportStatus.diperbaiki,
      note: 'Selang pembuangan dibersihkan.',
      assignedTechnician: 'Teknisi AC',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.logout();

    // Pada tahap 3/4 Diperbaiki, tombol konfirmasi mahasiswa TIDAK muncul
    await repo.login('2411001', '2411001');
    await tester.pumpWidget(MaterialApp(home: ReportDetailScreen(reportId: report.id, repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Selesai'), findsNothing);
    expect(find.text('Buka Kembali'), findsNothing);
    repo.logout();

    // Teknisi menandai Selesai (tahap 4/4), namun mahasiswa belum konfirmasi
    await repo.login('445566', '123456');
    repo.updateReportStatus(
      reportId: report.id,
      nextStatus: ReportStatus.selesai,
      note: 'Unit sudah diuji dingin normal.',
      assignedTechnician: 'Teknisi AC',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    expect(repo.completedReports, 0);
    expect(repo.activeReports, 1);
    repo.logout();

    // Stepper kartu tiket tetap menampilkan 4/4 Menunggu Konfirmasi dengan lingkaran 4 berlubang (!isCompleted)
    await repo.login('2411001', '2411001');
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Scaffold(
          body: ReportTicketCard(
            report: report,
            categoryIcon: Icons.ac_unit,
            categoryColor: const Color(0xFF0284C7),
            timeLabel: '30/11/2026',
            showProgressStepper: true,
            showUnratedHint: true,
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final painterWidget = tester.widget<CustomPaint>(find.byKey(const Key('lightning_progress_painter')));
    final pendingPainter = painterWidget.painter! as TicketLightningProgressPainter;
    expect(pendingPainter.activeIndex, 4);
    expect(pendingPainter.isCompleted, isFalse);
    expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
    expect(find.text('Tuntas'), findsNothing);
    expect(find.text('Ketuk untuk konfirmasi selesai & beri rating'), findsOneWidget);

    // Beranda mahasiswa memunculkan banner pengingat konfirmasi 4/4
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Scaffold(body: StudentHomeScreen(repository: repo, onNavigateToTab: (_) {})),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi & Nilai Sekarang'), findsOneWidget);

    // Pada ReportDetailScreen tahap 4/4 sebelum konfirmasi: tersedia Konfirmasi Selesai & Buka Kembali
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: ReportDetailScreen(reportId: report.id, repository: repo)));
    await tester.pumpAndSettle();
    final confirmBtn = find.text('Konfirmasi Selesai');
    final reopenBtn = find.text('Buka Kembali');
    await tester.ensureVisible(reopenBtn);
    await tester.pumpAndSettle();
    expect(confirmBtn, findsOneWidget);
    expect(reopenBtn, findsOneWidget);

    // Uji Buka Kembali dari tahap 4/4 mengembalikan ke Diproses
    await tester.tap(reopenBtn);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Setelah dinyalakan 10 menit masih menetes.');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Ajukan Reopen'));
    await tester.pumpAndSettle();
    expect(report.status, ReportStatus.diproses);
    repo.logout();

    // Teknisi menandai Selesai (4/4) lagi -> harus bertahap Diperbaiki lalu Selesai -> mahasiswa Konfirmasi Selesai
    await repo.login('445566', '123456');
    repo.updateReportStatus(
      reportId: report.id,
      nextStatus: ReportStatus.diperbaiki,
      note: 'Komponen drainase diganti baru.',
      assignedTechnician: 'Teknisi AC',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.updateReportStatus(
      reportId: report.id,
      nextStatus: ReportStatus.selesai,
      note: 'Uji dingin normal setelah penggantian drainase.',
      assignedTechnician: 'Teknisi AC',
      proofPhotoUrl: 'assets/images/sample_report.jpg',
    );
    repo.logout();

    await repo.login('2411001', '2411001');
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: ReportDetailScreen(reportId: report.id, repository: repo)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(confirmBtn);
    await tester.pumpAndSettle();
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    // Ulasan wajib diisi
    await tester.tap(find.widgetWithText(ElevatedButton, 'Konfirmasi Selesai').last);
    await tester.pumpAndSettle();
    expect(find.text('Ulasan kepuasan wajib diisi'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, 'AC dingin merata dan tidak bocor lagi.');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Konfirmasi Selesai').last);
    await tester.pumpAndSettle();

    expect(report.status, ReportStatus.selesai);
    expect(report.resolvedAt, isNotNull);
    expect(repo.completedReports, 1);
    expect(repo.activeReports, 0);

    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Scaffold(
          body: ReportTicketCard(
            report: report,
            categoryIcon: Icons.ac_unit,
            categoryColor: const Color(0xFF0284C7),
            timeLabel: '30/11/2026',
            showProgressStepper: true,
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final completedPainter =
        tester.widget<CustomPaint>(find.byKey(const Key('lightning_progress_painter'))).painter!
            as TicketLightningProgressPainter;
    expect(completedPainter.isCompleted, isTrue);
    expect(find.text('Tuntas'), findsOneWidget);
  });

  testWidgets('Teknisi default account 445566/123456 logs in to 3-tab portal (Laporan, Statistik, Akun)', (WidgetTester tester) async {
    await tester.pumpWidget(TechnoCareApp(repository: fakeRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'NIM'), '445566');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Teknisi Sarpras'), findsWidgets);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Akun'), findsOneWidget);
    expect(find.text('Gedung'), findsNothing);
    expect(find.text('Antrian'), findsNothing);

    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik Kinerja Teknisi'), findsOneWidget);

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Teknisi Sarpras UM'), findsOneWidget);
    expect(find.text('ID Teknisi: 445566'), findsOneWidget);
  });

  testWidgets('Admin Akun tab combines Mahasiswa and Teknisi management with segmented switcher', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('112233', '123456');

    await tester.pumpWidget(MaterialApp(home: MainPortalScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('Akun'), findsOneWidget);
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();

    expect(find.text('Mahasiswa (1)'), findsOneWidget);
    expect(find.text('Teknisi (1)'), findsOneWidget);

    await tester.tap(find.text('Teknisi (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Total: 1 Teknisi'), findsOneWidget);
    expect(find.text('ID: 445566'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah Teknisi'));
    await tester.pumpAndSettle();
    expect(find.text('Bidang Keahlian'), findsNothing);
    await tester.enterText(find.widgetWithText(TextFormField, 'Nama Lengkap'), 'Hendra Saputra');
    await tester.enterText(find.widgetWithText(TextFormField, 'ID / NIP Teknisi'), '556677');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Teknisi'));
    await tester.pumpAndSettle();

    expect(find.text('Teknisi (2)'), findsOneWidget);
    expect(find.text('Hendra Saputra'), findsOneWidget);

    repo.logout();
    expect(await repo.login('556677', '556677'), isTrue);
  });

  testWidgets('Three-role workflow: Admin forwards 2/4 without technician name, Teknisi claims with mandatory name and advances directly to 4/4', (WidgetTester tester) async {
    final repo = fakeRepository();
    await repo.login('2411001', '2411001');
    final report = await repo.createReport(
      categoryId: 'cat_elec',
      categoryName: 'Kelistrikan & Lampu',
      building: 'Gedung Putih',
      room: 'Ruang 105',
      title: 'Panel MCB berbunyi',
      description: 'Ada dengungan di box panel.',
      photos: ['assets/images/sample_report.jpg'],
    );
    repo.logout();

    // 1. Admin meneruskan Dilaporkan -> Diproses tanpa mengisi nama teknisi maupun foto
    await repo.login('112233', '123456');
    await tester.pumpWidget(MaterialApp(home: AdminDashboardScreen(repository: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perbarui Status').first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Masukkan nama teknisi...'), findsNothing);
    expect(find.text('Pilih Foto'), findsNothing);
    await tester.enterText(find.byType(TextFormField).last, 'Laporan valid, diteruskan ke tim teknisi.');
    final saveDiproses = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Diproses');
    await tester.ensureVisible(saveDiproses);
    await tester.pumpAndSettle();
    await tester.tap(saveDiproses);
    await tester.pumpAndSettle();
    expect(report.status, ReportStatus.diproses);
    expect(report.assignedTechnician, isNull);
    expect(find.text('Perbarui Status'), findsNothing);
    expect(find.text('Lihat Detail Tiket (Menunggu Teknisi)'), findsOneWidget);
    repo.logout();

    // 2. Teknisi mengambil tugas di Antrian Masuk dan wajib memasukkan nama yang memperbaiki
    PhotoPickerHelper.testPickedResult = (sourceName) async => PhotoSourceResult(
          path: 'assets/images/sample_report.jpg',
          paths: const ['assets/images/sample_report.jpg'],
          sourceName: sourceName,
        );
    await repo.login('445566', '123456');
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: MainPortalScreen(repository: repo)));
    await tester.pumpAndSettle();

    // Dashboard teknisi bergaya Admin namun mulai dari Diproses (tidak ada filter/tile Dilaporkan)
    expect(find.text('Tugas Perbaikan Teknisi'), findsOneWidget);
    expect(find.text('Dilaporkan'), findsNothing);
    expect(find.text('Diproses'), findsWidgets);
    expect(find.text('Diperbaiki'), findsWidgets);
    expect(find.text('Selesai'), findsWidgets);
    await tester.tap(find.text('Ambil Tugas').first);
    await tester.pumpAndSettle();

    final submitClaimBtn = find.widgetWithText(ElevatedButton, 'Konfirmasi Ambil Tugas');
    await tester.ensureVisible(submitClaimBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitClaimBtn);
    await tester.pumpAndSettle();
    expect(find.text('Nama teknisi wajib diisi'), findsOneWidget);
    expect(report.assignedTechnician, isNull);

    await tester.enterText(find.widgetWithText(TextFormField, 'Masukkan nama teknisi...'), 'Mas Hendra');
    await tester.enterText(find.byType(TextFormField).last, 'Sedang pengecekan panel MCB lantai 1.');
    await tester.ensureVisible(submitClaimBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitClaimBtn);
    await tester.pumpAndSettle();
    expect(report.assignedTechnician, 'Mas Hendra');
    expect(report.status, ReportStatus.diproses);

    // 3. Teknisi tidak bisa skip ke Selesai dan harus bertahap Diproses -> Diperbaiki -> Selesai
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    final updateTechBtn = find.text('Perbarui Status').first;
    await tester.ensureVisible(updateTechBtn);
    await tester.pumpAndSettle();
    await tester.tap(updateTechBtn);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, 'Diperbaiki'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Selesai'), findsNothing);
    final pickDiperbaikiBtn = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(pickDiperbaikiBtn);
    await tester.pumpAndSettle();
    await tester.tap(pickDiperbaikiBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil dari Kamera'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Koneksi terminal MCB dikencangkan.');
    final saveDiperbaiki = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Diperbaiki');
    await tester.ensureVisible(saveDiperbaiki);
    await tester.pumpAndSettle();
    await tester.tap(saveDiperbaiki);
    await tester.pumpAndSettle();
    expect(report.status, ReportStatus.diperbaiki);

    // 4. Dari Diperbaiki tidak bisa kembali ke Diproses; lanjut bertahap ke 4/4 Selesai
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.ensureVisible(updateTechBtn);
    await tester.pumpAndSettle();
    await tester.tap(updateTechBtn);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, 'Selesai'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Diproses'), findsNothing);
    final pickSelesaiBtn = find.widgetWithText(ElevatedButton, 'Pilih Foto');
    await tester.ensureVisible(pickSelesaiBtn);
    await tester.pumpAndSettle();
    await tester.tap(pickSelesaiBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil dari Kamera'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'MCB longgar sudah dikencangkan dan normal.');
    final saveSelesai = find.widgetWithText(ElevatedButton, 'Simpan Pembaruan Status ke Selesai');
    await tester.ensureVisible(saveSelesai);
    await tester.pumpAndSettle();
    await tester.tap(saveSelesai);
    await tester.pumpAndSettle();

    expect(report.status, ReportStatus.selesai);
    expect(report.isWaitingStudentConfirmation, isTrue);
  });
}
