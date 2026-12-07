import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:techno_care/data/facility_database.dart';
import 'package:techno_care/main.dart';
import 'package:techno_care/models/facility_models.dart';
import 'package:techno_care/screens/admin_students_screen.dart';
import 'package:techno_care/screens/admin_views.dart';
import 'package:techno_care/screens/create_report_dialog.dart';
import 'package:techno_care/screens/login_screen.dart';
import 'package:techno_care/screens/notification_dialog.dart';
import 'package:techno_care/screens/profile_screen.dart';
import 'package:techno_care/screens/report_detail_screen.dart';
import 'package:techno_care/screens/student_views.dart';
import 'package:techno_care/screens/technician_views.dart';
import 'package:techno_care/widgets/report_ticket_card.dart';

import 'support/fake_facility_database.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('QA Negative Auth & OTP Regression', () {
    test('rejects duplicate NIM, duplicate email, and non-campus emails on signup', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);

      expect(
        await repo.signUpStudent(
          name: 'Luar Kampus',
          nim: '2411099',
          prodi: 'S1 Informatika',
          email: 'luar@gmail.com',
          phone: '081234567899',
          password: 'Password123',
        ),
        contains('students.universitasmulia.ac.id'),
      );

      expect(
        await repo.signUpStudent(
          name: 'Duplikat NIM',
          nim: '2411001',
          prodi: 'S1 Informatika',
          email: 'baru@students.universitasmulia.ac.id',
          phone: '081234567899',
          password: 'Password123',
        ),
        contains('NIM sudah terdaftar'),
      );

      expect(
        await repo.signUpStudent(
          name: 'Duplikat Email',
          nim: '2411098',
          prodi: 'S1 Informatika',
          email: 'farid@students.universitasmulia.ac.id',
          phone: '081234567899',
          password: 'Password123',
        ),
        contains('Email kampus ini sudah terdaftar'),
      );
    });

    test('unconfirmed student cannot login via email or NIM until OTP verified, and invalidDomain does not increment lockout', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);

      expect(
        await repo.signUpStudent(
          name: 'Siti Rahma',
          nim: '2411055',
          prodi: 'S1 Farmasi',
          email: 'siti@students.universitasmulia.ac.id',
          phone: '081255667788',
          password: 'RahmaPassword1',
        ),
        isNull,
      );

      // 6 percobaan domain non-kampus tidak memicu lockout brute-force
      for (int i = 0; i < 6; i++) {
        expect(
          await repo.loginDetailed('siti@gmail.com', 'RahmaPassword1'),
          LoginStatus.invalidDomain,
        );
      }

      // Belum verifikasi OTP -> ditolak dengan emailNotConfirmed (baik lewat Email maupun NIM)
      expect(
        await repo.loginDetailed('siti@students.universitasmulia.ac.id', 'RahmaPassword1'),
        LoginStatus.emailNotConfirmed,
      );
      expect(
        await repo.loginDetailed('2411055', 'RahmaPassword1'),
        LoginStatus.emailNotConfirmed,
      );

      // Resend OTP berhasil
      expect(await repo.resendStudentSignupOtp('siti@students.universitasmulia.ac.id'), isNull);
      expect(server.resendOtpCount, 1);

      // Verifikasi OTP berhasil -> langsung login
      expect(
        await repo.verifyStudentSignupOtp(
          email: 'siti@students.universitasmulia.ac.id',
          token: '123456',
        ),
        isNull,
      );
      expect(repo.isLoggedIn, isTrue);
      expect(repo.currentUser?.nim, '2411055');
    });
  });

  group('QA RBAC & Privilege Escalation Guards', () {
    test('Mahasiswa and Teknisi cannot call Admin mutation endpoints', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);

      for (final creds in const [('2411001', '2411001'), ('teknisi1', '123456')]) {
        expect(await repo.login(creds.$1, creds.$2), isTrue);
        expect(
          await repo.addTechnician(
            name: 'Teknisi Ilegal',
            employeeId: 'ilegal1',
            initialPassword: 'Password123',
          ),
          isFalse,
        );
        expect(
          repo.updateTechnician(id: 'u_teknisi', name: 'Dibajak'),
          isFalse,
        );
        expect(repo.setAccountPassword('u_teknisi', 'PasswordBaru1'), isFalse);
        expect(repo.addBuilding('Gedung Ilegal'), isFalse);
        expect(repo.addCategory(name: 'Kategori Ilegal'), isFalse);
        repo.deleteAccount('u_teknisi');
        expect(server.users.any((u) => u.id == 'u_teknisi'), isTrue);
        repo.logout();
      }
    });

    test('Admin cannot mutate student profile and cannot call updateOwnStudentProfile', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('admin', '123456');

      expect(
        await repo.updateOwnStudentProfile(phone: '081299990000', prodi: 'S1 Hukum'),
        isNotNull,
      );
      expect(
        await repo.addStudent(name: 'Ilegal', nim: '2411777', prodi: 'S1 Hukum'),
        isFalse,
      );
      expect(
        repo.updateStudent(id: 'u_farid', name: 'Diubah', prodi: 'S1 Hukum'),
        isFalse,
      );
      expect(repo.setAccountPassword('u_farid', 'PasswordBaru1'), isFalse);
      repo.deleteAccount('u_farid');
      expect(server.users.any((u) => u.id == 'u_farid'), isTrue);
    });

    test('Master data protects minimum 1 building and 1 category from deletion', () async {
      final repo = fakeRepository();
      await repo.login('admin', '123456');

      while (repo.buildings.length > 1) {
        expect(repo.deleteBuilding(repo.buildings.last), isTrue);
      }
      expect(repo.deleteBuilding(repo.buildings.single), isFalse);

      while (repo.categories.length > 1) {
        expect(repo.deleteCategory(repo.categories.last.id), isTrue);
      }
      expect(repo.deleteCategory(repo.categories.single.id), isFalse);
    });
  });

  group('QA Self-Profile & Password Hardening', () {
    test('updateOwnStudentProfile validates phone, handles offline without mutating local user, and persists online', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('2411001', '2411001');

      expect(
        await repo.updateOwnStudentProfile(phone: '12345', prodi: 'S1 Hukum'),
        contains('minimal 9 digit'),
      );
      expect(
        await repo.updateOwnStudentProfile(phone: '081299887766', prodi: ''),
        contains('wajib dipilih'),
      );

      // Offline gagal dan tidak mengubah nilai di memori
      server.offline = true;
      expect(
        await repo.updateOwnStudentProfile(phone: '081299887766', prodi: 'S1 Hukum'),
        contains('Gagal menyimpan'),
      );
      expect(repo.currentUser?.phone, '081234567890');
      expect(repo.currentUser?.prodi, 'S1 Informatika');

      // Online berhasil
      server.offline = false;
      expect(
        await repo.updateOwnStudentProfile(phone: '081299887766', prodi: 'S1 Hukum'),
        isNull,
      );
      expect(repo.currentUser?.phone, '081299887766');
      expect(repo.currentUser?.prodi, 'S1 Hukum');
      expect(server.users.firstWhere((u) => u.id == 'u_farid').prodi, 'S1 Hukum');
    });

    test('changePassword rejects identical new password without mutating server', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('admin', '123456');

      expect(
        await repo.changePassword(oldPassword: '123456', newPassword: '123456'),
        isFalse,
      );
      expect(repo.lastDbError, contains('harus berbeda'));
      expect(server.passwords['admin'], '123456');
    });
  });

  group('QA Report Workflow Transitions', () {
    test('enforces strict role transition rules: Admin cannot jump to Diperbaiki/Selesai, Teknisi cannot touch Dilaporkan', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('2411001', '2411001');
      final report = await repo.createReport(
        categoryId: 'cat_ac',
        categoryName: 'AC & Pendingin Ruangan',
        building: 'Gedung Putih',
        room: 'A-101',
        title: 'AC tidak menyala',
        description: 'Mati total sejak jam 8.',
      );
      repo.logout();

      // Teknisi tidak boleh langsung ubah tiket Dilaporkan
      await repo.login('teknisi1', '123456');
      expect(
        repo.updateReportStatus(
          reportId: report.id,
          nextStatus: ReportStatus.diperbaiki,
          note: 'Lompat status.',
        ),
        isFalse,
      );
      expect(
        repo.claimReportByTechnician(
          reportId: report.id,
          technicianName: 'Andi',
          note: 'Klaim ilegal.',
        ),
        isFalse,
      );
      repo.logout();

      // Admin tidak boleh lompat langsung ke Diperbaiki atau Selesai
      await repo.login('admin', '123456');
      expect(
        repo.updateReportStatus(
          reportId: report.id,
          nextStatus: ReportStatus.diperbaiki,
          note: 'Lompat.',
        ),
        isFalse,
      );
      expect(
        repo.updateReportStatus(
          reportId: report.id,
          nextStatus: ReportStatus.selesai,
          note: 'Lompat selesai.',
        ),
        isFalse,
      );
      expect(
        repo.updateReportStatus(
          reportId: report.id,
          nextStatus: ReportStatus.diproses,
          note: 'Valid, diteruskan ke teknisi.',
        ),
        isTrue,
      );
    });
  });

  group('QA Responsive 320px + 1.25x Font Scale Zero-Overflow', () {
    testWidgets('LoginScreen, ProfileScreen, and AdminStudentsScreen render cleanly at 320px with 1.25x text scale', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;

      final repo = fakeRepository();
      await tester.pumpWidget(
        MaterialApp(
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(textScaler: const TextScaler.linear(1.25)),
            child: child!,
          ),
          home: LoginScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('auth_tab_signup')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await repo.login('2411001', '2411001');
      await tester.pumpWidget(
        MaterialApp(
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(textScaler: const TextScaler.linear(1.25)),
            child: child!,
          ),
          home: ProfileScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      repo.logout();
      await repo.login('admin', '123456');
      await tester.pumpWidget(
        MaterialApp(
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(textScaler: const TextScaler.linear(1.25)),
            child: child!,
          ),
          home: AdminStudentsScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    });
  });

  group('QA P0 Regression Guards (QA-01, QA-02, QA-03)', () {
    test('QA-01: Mahasiswa only loads own profile row (cannot read other students PII)', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.signUpStudent(
        name: 'Mahasiswa Lain',
        nim: '2411090',
        prodi: 'S1 Hukum',
        email: 'lain@students.universitasmulia.ac.id',
        phone: '081900001111',
        password: 'PasswordLain1',
      );
      await repo.verifyStudentSignupOtp(
        email: 'lain@students.universitasmulia.ac.id',
        token: '123456',
      );

      // Mahasiswa hanya melihat profil miliknya sendiri (bukan Farid, Admin, atau Teknisi)
      expect(repo.allUsers.length, 1);
      expect(repo.allUsers.single.nim, '2411090');
      expect(repo.allUsers.any((u) => u.phone == '081234567890'), isFalse);

      // Admin tetap melihat semua profil
      repo.logout();
      await repo.login('admin', '123456');
      expect(repo.students.length, 2);
    });

    testWidgets('QA-02: MainPortalScreen displays global_db_error_banner when background DB write fails', (tester) async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('2411001', '2411001');

      await tester.pumpWidget(MaterialApp(home: MainPortalScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('global_db_error_banner')), findsNothing);

      // Simulasi gagal tulis saat offline
      server.offline = true;
      repo.markNotificationsAsRead();
      await repo.flushDatabase();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('global_db_error_banner')), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);

      // Tutup banner error
      await tester.tap(find.byTooltip('Tutup pesan error'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('global_db_error_banner')), findsNothing);
    });

    testWidgets('QA-03: Student Rating Dialog renders 5 stars with zero RenderFlex overflow at 320px and 360px', (tester) async {
      for (final width in const [320.0, 360.0]) {
        tester.view.physicalSize = Size(width * 2, 640 * 2);
        tester.view.devicePixelRatio = 2.0;

        final server = FakeServer();
        final repo = fakeRepository(server);
        await repo.login('2411001', '2411001');
        final report = await repo.createReport(
          categoryId: 'cat_ac',
          categoryName: 'AC & Pendingin Ruangan',
          building: 'Gedung Putih',
          room: 'B-201',
          title: 'AC Mati',
          description: 'Tidak dingin.',
        );
        repo.logout();
        await repo.login('admin', '123456');
        repo.updateReportStatus(
          reportId: report.id,
          nextStatus: ReportStatus.diproses,
          note: 'Diteruskan.',
        );
        repo.logout();
        await repo.login('teknisi1', '123456');
        repo.updateReportStatus(
          reportId: report.id,
          nextStatus: ReportStatus.diperbaiki,
          note: 'Diperbaiki.',
          assignedTechnician: 'Andi',
          proofPhotoUrl: 'assets/images/sample_report.jpg',
        );
        repo.updateReportStatus(
          reportId: report.id,
          nextStatus: ReportStatus.selesai,
          note: 'Tuntas.',
          proofPhotoUrl: 'assets/images/sample_report.jpg',
        );
        repo.logout();
        await repo.login('2411001', '2411001');

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: ReportDetailScreen(reportId: report.id, repository: repo),
          ),
        );
        await tester.pumpAndSettle();

        final confirmBtn = find.text('Konfirmasi Selesai');
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi & Nilai Perbaikan'), findsOneWidget);
        expect(find.byTooltip('Beri 5 bintang'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    });
  });

  group('QA P1 Regression Guards (QA-06, QA-07, QA-08, QA-12)', () {
    test('QA-06: logout clears in-memory caches immediately', () async {
      final repo = fakeRepository();
      await repo.login('admin', '123456');
      expect(repo.allUsers, isNotEmpty);
      expect(repo.buildings, isNotEmpty);

      repo.logout();
      expect(repo.allUsers, isEmpty);
      expect(repo.reports, isEmpty);
      expect(repo.notifications, isEmpty);
      expect(repo.buildings, isEmpty);
      expect(repo.categories, isEmpty);
    });

    testWidgets('QA-07: unconfirmed student logging in via NIM can open OTP verification screen', (tester) async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.signUpStudent(
        name: 'Rina',
        nim: '2411066',
        prodi: 'S1 Akuntansi',
        email: 'rina@students.universitasmulia.ac.id',
        phone: '081266778899',
        password: 'RinaPassword1',
      );

      await tester.pumpWidget(TechnoCareApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('login_identifier_field')), '2411066');
      await tester.enterText(find.byKey(const Key('login_password_field')), 'RinaPassword1');
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Masukkan OTP'), findsOneWidget);
      await tester.tap(find.text('Masukkan OTP'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('otp_email_field')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('otp_email_field')),
        'rina@students.universitasmulia.ac.id',
      );
      await tester.enterText(find.byKey(const Key('otp_code_field')), '123456');
      await tester.tap(find.byKey(const Key('otp_verify_button')));
      await tester.pumpAndSettle();

      expect(repo.isLoggedIn, isTrue);
      expect(repo.currentUser?.nim, '2411066');
    });

    test('QA-08: resetAccountPassword guards short usernames & student report guards reject invalid states/ratings', () async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('admin', '123456');
      expect(
        await repo.addTechnician(
          name: 'Teknisi Pendek',
          employeeId: 'tek1',
          initialPassword: 'PasswordTek1',
        ),
        isTrue,
      );
      final shortTech = repo.technicians.firstWhere((t) => t.username == 'tek1');
      expect(repo.resetAccountPassword(shortTech.id), isFalse);
      expect(repo.lastDbError, contains('kurang dari 8 karakter'));
      repo.logout();

      await repo.login('2411001', '2411001');
      final report = await repo.createReport(
        categoryId: 'cat_ac',
        categoryName: 'AC & Pendingin Ruangan',
        building: 'Gedung Putih',
        room: 'A-101',
        title: 'AC Bocor',
        description: 'Menetes.',
      );
      expect(
        repo.completeReportByStudent(reportId: report.id, rating: 5, comment: 'Belum selesai'),
        isFalse,
      );
      expect(
        repo.reopenReportByStudent(reportId: report.id, reason: 'Belum selesai'),
        isFalse,
      );
      expect(
        repo.rateReportByStudent(reportId: report.id, rating: 0, comment: 'Invalid rating'),
        isFalse,
      );
      expect(
        repo.rateReportByStudent(reportId: report.id, rating: 6, comment: 'Invalid rating'),
        isFalse,
      );
    });

    testWidgets('QA-12: Batalkan Laporan Ini requires confirmation dialog and shows Dibatalkan Pelapor badge', (tester) async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('2411001', '2411001');
      final report = await repo.createReport(
        categoryId: 'cat_elec',
        categoryName: 'Kelistrikan & Lampu',
        building: 'Gedung FEB',
        room: 'R-202',
        title: 'Lampu Redup',
        description: 'Hampir mati.',
      );

      await tester.pumpWidget(
        MaterialApp(home: ReportDetailScreen(reportId: report.id, repository: repo)),
      );
      await tester.pumpAndSettle();

      final cancelBtn = find.text('Batalkan Laporan Ini');
      await tester.ensureVisible(cancelBtn);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      expect(find.text('Batalkan Laporan?'), findsOneWidget);

      // Batal di dialog -> status tetap Dilaporkan
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(report.status, ReportStatus.dilaporkan);

      // Konfirmasi Ya, Batalkan -> status dibatalkan pelapor
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Batalkan'));
      await tester.pumpAndSettle();
      expect(report.status, ReportStatus.ditolak);
      expect(report.isCancelledByStudent, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportTicketCard(
              report: report,
              categoryIcon: Icons.lightbulb_outline,
              categoryColor: const Color(0xFF15803D),
              timeLabel: 'Baru saja',
              showProgressStepper: true,
              onTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dibatalkan Pelapor'), findsOneWidget);
      expect(find.text('Ditolak Sarpras'), findsNothing);
    });
  });

  group('QA P2 & P3 Regression Guards (QA-13 to QA-23)', () {
    testWidgets('QA-13 & QA-21: compact 320px AppBar adapts badge and IndexedStack omits dead CreateReportScreen', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final repo = fakeRepository();
      await repo.login('2411001', '2411001');
      await tester.pumpWidget(MaterialApp(home: MainPortalScreen(repository: repo)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Mhs'), findsOneWidget);
      expect(find.byType(CreateReportScreen), findsNothing);
      repo.logout();

      await repo.login('teknisi1', '123456');
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: MainPortalScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Teknisi'), findsOneWidget);
    });

    testWidgets('QA-15: rejected monitoring label, tech stats scope, and campus transparency sub-tab shortcut', (tester) async {
      final repo = fakeRepository();
      await repo.login('2411001', '2411001');
      final report = await repo.createReport(
        categoryId: 'cat_ac',
        categoryName: 'AC & Pendingin Ruangan',
        building: 'Gedung Putih',
        room: 'R-202',
        title: 'AC tidak dingin',
        description: 'Hanya keluar angin.',
      );
      repo.logout();

      await repo.login('admin', '123456');
      repo.updateReportStatus(
        reportId: report.id,
        nextStatus: ReportStatus.ditolak,
        note: 'Bukan aset kampus.',
      );
      await tester.pumpWidget(MaterialApp(home: ReportDetailScreen(reportId: report.id, repository: repo)));
      await tester.pumpAndSettle();
      expect(find.text('Mode Pemantauan Admin: Laporan ditolak Sarpras.'), findsOneWidget);
      expect(find.text('Mode Pemantauan Admin: Diteruskan ke tim teknisi.'), findsNothing);
      repo.logout();

      await repo.login('teknisi1', '123456');
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: AdminStatsScreen(repository: repo, isTechnicianScope: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dilaporkan'), findsNothing);
      expect(find.text('Ditolak'), findsNothing);
      repo.logout();

      await repo.login('2411001', '2411001');
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: MainPortalScreen(repository: repo)));
      await tester.pumpAndSettle();
      final transparencyBtn = find.text('Pantau Laporan Diproses, Diperbaiki & Selesai');
      await tester.ensureVisible(transparencyBtn);
      await tester.tap(transparencyBtn);
      await tester.pumpAndSettle();
      expect(find.text('Tidak Ada Laporan Mahasiswa yang Cocok'), findsOneWidget);
    });

    testWidgets('QA-16: AdminDashboard, TechnicianDashboard, and AdminStudents provide RefreshIndicator', (tester) async {
      final repo = fakeRepository();
      await repo.login('admin', '123456');
      await tester.pumpWidget(MaterialApp(home: AdminDashboardScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.byType(RefreshIndicator), findsOneWidget);

      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: AdminStudentsScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.byType(RefreshIndicator), findsOneWidget);
      repo.logout();

      await repo.login('teknisi1', '123456');
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: TechnicianDashboardScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.byType(RefreshIndicator), findsOneWidget);
    });

    testWidgets('QA-22 & QA-23: NotificationSheet clamps fresh timestamps and confirmation CTA meets 44px touch target', (tester) async {
      final server = FakeServer();
      final repo = fakeRepository(server);
      await repo.login('2411001', '2411001');
      final report = await repo.createReport(
        categoryId: 'cat_elec',
        categoryName: 'Kelistrikan & Lampu',
        building: 'Gedung FEB',
        room: 'R-105',
        title: 'Lampu ruang mati',
        description: 'Tidak menyala.',
      );
      repo.logout();

      await repo.login('admin', '123456');
      repo.updateReportStatus(
        reportId: report.id,
        nextStatus: ReportStatus.diproses,
        note: 'Diteruskan.',
      );
      repo.logout();

      await repo.login('teknisi1', '123456');
      repo.updateReportStatus(
        reportId: report.id,
        nextStatus: ReportStatus.diperbaiki,
        note: 'Diganti.',
        assignedTechnician: 'Teknisi Uji',
        proofPhotoUrl: 'assets/images/sample_report.jpg',
      );
      repo.updateReportStatus(
        reportId: report.id,
        nextStatus: ReportStatus.selesai,
        note: 'Selesai.',
        assignedTechnician: 'Teknisi Uji',
        proofPhotoUrl: 'assets/images/sample_report.jpg',
      );
      repo.logout();

      await repo.login('2411001', '2411001');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudentHomeScreen(repository: repo, onNavigateToTab: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final ctaRect = tester.getRect(find.ancestor(
        of: find.text('Konfirmasi & Nilai Sekarang'),
        matching: find.byType(InkWell),
      ).first);
      expect(ctaRect.height, greaterThanOrEqualTo(44));

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Scaffold(body: NotificationSheet(repository: repo)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Baru saja'), findsWidgets);
      expect(find.text('0m lalu'), findsNothing);
    });

    testWidgets('Play Store Account Deletion: student deletes own account with password, reports anonymized, staff hidden', (tester) async {
      final server = FakeServer();
      final repo = fakeRepository(server);

      // Admin tidak melihat menu Hapus Akun dan ditolak oleh repository
      await repo.login('admin', '123456');
      await tester.pumpWidget(MaterialApp(home: ProfileScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile_delete_account_item')), findsNothing);
      expect(await repo.deleteOwnStudentAccount('123456'), isNotNull);
      repo.logout();

      // Mahasiswa buat laporan lalu buka Hapus Akun di Profil
      await repo.login('2411001', '2411001');
      await repo.createReport(
        categoryId: 'cat_ac',
        categoryName: 'AC & Pendingin Ruangan',
        building: 'Gedung Putih',
        room: 'R-102',
        title: 'AC bunyi keras',
        description: 'Baling-baling bergetar.',
      );

      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: ProfileScreen(repository: repo)));
      await tester.pumpAndSettle();

      final deleteTile = find.byKey(const Key('profile_delete_account_item'));
      await tester.ensureVisible(deleteTile);
      await tester.tap(deleteTile);
      await tester.pumpAndSettle();

      // Password salah ditolak
      await tester.enterText(find.byKey(const Key('delete_account_password_field')), 'salah123');
      await tester.tap(find.byKey(const Key('delete_account_confirm_button')));
      await tester.pumpAndSettle();
      expect(find.text('Password saat ini salah.'), findsOneWidget);
      expect(repo.isLoggedIn, isTrue);

      // Password benar -> akun dihapus, logout, dan laporan + timeline dianonimkan
      await tester.enterText(find.byKey(const Key('delete_account_password_field')), '2411001');
      await tester.tap(find.byKey(const Key('delete_account_confirm_button')));
      await tester.pumpAndSettle();

      expect(repo.isLoggedIn, isFalse);
      expect(server.users.any((u) => u.username == '2411001'), isFalse);
      expect(server.reports.single.reporterName, 'Pelapor (Akun Dihapus)');
      expect(server.reports.single.reporterNim, 'deleted');
      expect(
        server.reports.single.timeline
            .where((e) => e.role == 'Mahasiswa Pelapor')
            .every((e) => e.actor == 'Pelapor (Akun Dihapus)'),
        isTrue,
      );
      expect(server.reports.single.supporterNims, isNot(contains('2411001')));
    });

    test('Security Poin 10-11: JPEG EXIF stripper removes APP1/GPS, CSPRNG filenames, 8-char password & OTP recovery', () async {
      // 1. JPEG dengan segmen APP1 (EXIF/GPS) + APP0 (JFIF) + SOS (data piksel)
      final jpegWithExif = Uint8List.fromList([
        0xFF, 0xD8, // SOI
        0xFF, 0xE0, 0x00, 0x04, 0x4A, 0x46, // APP0 JFIF (pertahankan)
        0xFF, 0xE1, 0x00, 0x08, 0x45, 0x78, 0x69, 0x66, 0x00, 0x00, // APP1 EXIF (buang)
        0xFF, 0xFE, 0x00, 0x05, 0x47, 0x50, 0x53, // COM comment (buang)
        0xFF, 0xDA, 0x00, 0x02, 0x11, 0x22, 0xFF, 0xD9, // SOS + image data + EOI
      ]);
      final stripped = FacilityDatabase.stripJpegExifMetadata(jpegWithExif);
      expect(stripped, Uint8List.fromList([
        0xFF, 0xD8,
        0xFF, 0xE0, 0x00, 0x04, 0x4A, 0x46,
        0xFF, 0xDA, 0x00, 0x02, 0x11, 0x22, 0xFF, 0xD9,
      ]));

      // 2. Nama file acak CSPRNG cocok pola allowlist dan tidak berulang
      final f1 = FacilityDatabase.generateRandomPhotoFilename('jpg');
      final f2 = FacilityDatabase.generateRandomPhotoFilename('jpg');
      expect(RegExp(r'^[0-9a-f]{32}\.jpg$').hasMatch(f1), isTrue);
      expect(f1, isNot(f2));

      // 3. Kebijakan password minimal 8 karakter & verifikasi OTP reset password di dalam aplikasi
      expect(minPasswordLength, 8);
      final server = FakeServer();
      final repo = fakeRepository(server);
      expect(await repo.requestPasswordReset('farid@students.universitasmulia.ac.id'), isNull);
      expect(
        await repo.verifyPasswordRecoveryOtp(
          email: 'farid@students.universitasmulia.ac.id',
          token: '000000',
        ),
        isNotNull,
      );
      expect(
        await repo.verifyPasswordRecoveryOtp(
          email: 'farid@students.universitasmulia.ac.id',
          token: '654321',
        ),
        isNull,
      );
      expect(repo.isPasswordRecoveryPending, isTrue);
      expect(await repo.completePasswordRecovery('pendek7'), contains('minimal 8 karakter'));
      expect(await repo.completePasswordRecovery('MuliaAman2026'), isNull);
      expect(await repo.login('2411001', 'MuliaAman2026'), isTrue);
    });
  });
}

