import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:techno_care/data/facility_database.dart';
import 'package:techno_care/models/facility_models.dart';
import 'package:techno_care/state/facility_repository.dart';

void main() {
  late Directory testDbDir;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    testDbDir = await Directory.systemTemp.createTemp('techno_care_db_test_');
  });

  tearDown(() async {
    if (await testDbDir.exists()) {
      await testDbDir.delete(recursive: true);
    }
  });

  test('SQLite persists users, buildings, categories, reports, timeline, and notifications across restarts', () async {
    final dbPath = p.join(testDbDir.path, 'persistence_test.db');

    final repo1 = FacilityRepository(
      database: FacilityDatabase(dbPath: dbPath, factory: databaseFactoryFfiNoIsolate),
    );
    await repo1.initDatabase();

    // Seed awal: 3 akun (112233 + 2411001 + 445566), 5 gedung, 8 kategori, 0 laporan
    expect(repo1.allUsers.length, 3);
    expect(repo1.buildings.length, 5);
    expect(repo1.categories.length, 8);
    expect(repo1.reports, isEmpty);

    // Login sebagai admin untuk menambah mahasiswa, teknisi, gedung, dan kategori
    expect(await repo1.login('112233', '123456'), isTrue);
    expect(
      repo1.addStudent(
        name: 'Siti Aminah',
        nim: '2411099',
        prodi: 'S1 Informatika',
      ),
      isTrue,
    );
    expect(
      repo1.addTechnician(
        name: 'Budi Teknisi',
        employeeId: '556677',
      ),
      isTrue,
    );
    expect(repo1.addBuilding('Gedung Rektorat'), isTrue);
    expect(repo1.addCategory(name: 'Lift Kampus', icon: Icons.elevator_rounded), isTrue);
    repo1.logout();

    // Login mahasiswa & buat laporan
    expect(await repo1.login('2411001', '2411001'), isTrue);
    final created = repo1.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Rektorat',
      room: 'Ruang Rapat Lt. 3',
      title: 'AC ruang rapat mati total',
      description: 'Tidak menyala saat rapat koordinasi.',
      photos: ['assets/images/sample_ac.jpg'],
    );
    repo1.logout();

    // Admin (112233 / 123456) meneruskan laporan ke Diproses (tanpa menunjuk nama teknisi)
    expect(await repo1.login('112233', '123456'), isTrue);
    expect(
      repo1.updateReportStatus(
        reportId: created.id,
        nextStatus: ReportStatus.diproses,
        note: 'Diteruskan ke tim teknisi.',
      ),
      isTrue,
    );
    expect(
      repo1.updateReportStatus(
        reportId: created.id,
        nextStatus: ReportStatus.diperbaiki,
        note: 'Admin tidak boleh melangkahi teknisi.',
      ),
      isFalse,
    );
    repo1.markNotificationsAsRead();
    repo1.logout();

    // Teknisi (445566 / 123456) mengambil tugas dengan nama penanggung jawab, wajib bertahap Diproses -> Diperbaiki -> Selesai (tanpa skip & tanpa kembali)
    expect(await repo1.login('445566', '123456'), isTrue);
    expect(
      repo1.claimReportByTechnician(
        reportId: created.id,
        technicianName: 'Andi Wijaya',
        note: 'Membawa alat cek MCB ke lokasi.',
      ),
      isTrue,
    );
    expect(
      repo1.updateReportStatus(
        reportId: created.id,
        nextStatus: ReportStatus.selesai,
        note: 'Skip langsung harus ditolak.',
        assignedTechnician: 'Andi Wijaya',
        proofPhotoUrl: 'assets/images/sample_report.jpg',
      ),
      isFalse,
    );
    expect(
      repo1.updateReportStatus(
        reportId: created.id,
        nextStatus: ReportStatus.diperbaiki,
        note: 'Kabel dan MCB diperbaiki.',
        assignedTechnician: 'Andi Wijaya',
        proofPhotoUrl: 'assets/images/sample_report.jpg',
      ),
      isTrue,
    );
    expect(
      repo1.updateReportStatus(
        reportId: created.id,
        nextStatus: ReportStatus.diproses,
        note: 'Mundur status harus ditolak.',
        assignedTechnician: 'Andi Wijaya',
      ),
      isFalse,
    );
    expect(
      repo1.updateReportStatus(
        reportId: created.id,
        nextStatus: ReportStatus.selesai,
        note: 'MCB AC sudah diganti dan normal.',
        assignedTechnician: 'Andi Wijaya',
        proofPhotoUrl: 'assets/images/sample_report.jpg',
      ),
      isTrue,
    );
    repo1.logout();
    expect(await repo1.login('2411099', '2411099'), isTrue);
    expect(repo1.supportExistingReport(created.id), isTrue);
    expect(repo1.supportExistingReport(created.id), isFalse);
    await repo1.closeDatabase();

    // Simulasikan restart aplikasi dengan repository baru pada file DB yang sama
    final repo2 = FacilityRepository(
      database: FacilityDatabase(dbPath: dbPath, factory: databaseFactoryFfiNoIsolate),
    );
    await repo2.initDatabase();

    expect(repo2.allUsers.length, 5);
    expect(await repo2.login('112233', '123456'), isTrue);
    expect(repo2.notifications.length, 4);
    expect(repo2.unreadNotificationCount, 3);
    repo2.logout();
    expect(await repo2.login('445566', '123456'), isTrue);
    expect(repo2.notifications.length, 1);
    repo2.logout();
    expect(await repo2.login('2411099', '2411099'), isTrue);
    expect(repo2.notifications.length, 1);
    expect(repo2.unreadNotificationCount, 1);
    repo2.logout();
    expect(repo2.buildings.contains('Gedung Rektorat'), isTrue);
    expect(repo2.categories.any((c) => c.name == 'Lift Kampus'), isTrue);

    expect(repo2.reports.length, 1);
    final loaded = repo2.reports.first;
    expect(loaded.code, created.code);
    expect(loaded.title, 'AC ruang rapat mati total');
    expect(loaded.status, ReportStatus.selesai);
    expect(loaded.isStudentConfirmed, isFalse);
    expect(loaded.assignedTechnician, 'Andi Wijaya');
    expect(loaded.photos, ['assets/images/sample_ac.jpg']);
    expect(loaded.proofPhotos, ['assets/images/sample_report.jpg']);
    expect(loaded.meTooCount, 2);
    expect(loaded.supporterNims, ['2411099']);
    expect(loaded.timeline.length, 5);
    expect(loaded.timeline.last.note, 'MCB AC sudah diganti dan normal.');

    // Pelapor mengonfirmasi selesai (is_student_confirmed = 1) dan tersimpan persisten
    expect(await repo2.login('2411001', '2411001'), isTrue);
    expect(
      repo2.completeReportByStudent(
        reportId: loaded.id,
        rating: 5,
        comment: 'Sudah dingin kembali.',
      ),
      isTrue,
    );
    await repo2.closeDatabase();

    final repo3 = FacilityRepository(
      database: FacilityDatabase(dbPath: dbPath, factory: databaseFactoryFfiNoIsolate),
    );
    await repo3.initDatabase();
    final confirmedReport = repo3.reports.first;
    expect(confirmedReport.isStudentConfirmed, isTrue);
    expect(confirmedReport.isTrulyCompleted, isTrue);
    expect(confirmedReport.resolvedAt, isNotNull);
    expect(confirmedReport.rating, 5);

    // Pelapor membuka kembali (reopen) mereset is_student_confirmed ke false & Diproses
    expect(await repo3.login('2411001', '2411001'), isTrue);
    expect(
      repo3.reopenReportByStudent(
        reportId: confirmedReport.id,
        reason: 'Bocor lagi setelah 1 jam.',
      ),
      isTrue,
    );
    await repo3.closeDatabase();

    final repo4 = FacilityRepository(
      database: FacilityDatabase(dbPath: dbPath, factory: databaseFactoryFfiNoIsolate),
    );
    await repo4.initDatabase();
    expect(repo4.reports.first.status, ReportStatus.diproses);
    expect(repo4.reports.first.isStudentConfirmed, isFalse);
    expect(repo4.reports.first.resolvedAt, isNull);
    await repo4.closeDatabase();
  });
}

