import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:techno_care/data/facility_database.dart';
import 'package:techno_care/models/facility_models.dart';

import 'support/fake_facility_database.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('reportFromRow membaca baris PostgREST beserta linimasa tertanam', () {
    final report = FacilityDatabase.reportFromRow({
      'id': 'rep_1',
      'code': 'LP-2026-0007',
      'reporter_id': '6f1c0a52-0000-0000-0000-000000000001',
      'reporter_name': 'Farid Noor Rahman',
      'reporter_nim': '2411001',
      'category_id': 'cat_ac',
      'category_name': 'AC & Pendingin Ruangan',
      'building': 'Gedung Putih',
      'room': 'B-201',
      'title': 'AC mati',
      'description': 'Tidak dingin sejak pagi',
      'status': 'diperbaiki',
      'assigned_technician': 'Andi',
      'photos': ['https://x.supabase.co/storage/v1/object/public/report-photos/a.jpg'],
      'proof_photos': <String>[],
      'created_at': '2026-12-04T01:00:00+00:00',
      'updated_at': '2026-12-04T02:30:00.123456+00:00',
      'resolved_at': null,
      'rating': null,
      'rating_comment': null,
      'me_too_count': 3,
      'supporter_nims': ['2411002', '2411003'],
      'is_student_confirmed': false,
      'report_timeline': [
        {
          'id': 1,
          'report_id': 'rep_1',
          'status': 'dilaporkan',
          'actor': 'Farid Noor Rahman (2411001)',
          'role': 'Mahasiswa Pelapor',
          'note': 'Laporan dikirim.',
          'created_at': '2026-12-04T01:00:00+00:00',
          'proof_photo_url': null,
        },
      ],
    });

    expect(report.code, 'LP-2026-0007');
    expect(report.status, ReportStatus.diperbaiki);
    expect(report.createdAt.isAtSameMomentAs(DateTime.utc(2026, 12, 4, 1)), isTrue);
    expect(report.createdAt.isUtc, isFalse);
    expect(report.supporterNims, ['2411002', '2411003']);
    expect(report.timeline.single.note, 'Laporan dikirim.');
    // List harus bisa ditambah (repository menambah linimasa di memori)
    report.timeline.add(report.timeline.first);
    report.proofPhotos.add('x');
  });

  test('ikon kategori disimpan sebagai nama, bukan code point', () {
    expect(FacilityDatabase.keyFromIcon(Icons.elevator_rounded), 'elevator_rounded');
    expect(FacilityDatabase.iconFromKey('elevator_rounded'), Icons.elevator_rounded);
    expect(FacilityDatabase.iconFromKey('ikon_tidak_dikenal'), Icons.category_outlined);
  });

  testWidgets('perubahan dari HP teknisi sampai ke objek laporan yang dipegang HP mahasiswa', (tester) async {
    final server = FakeServer()..realtime = true;
    final studentDevice = fakeRepository(server);
    final adminDevice = fakeRepository(server);
    final techDevice = fakeRepository(server);

    await studentDevice.login('2411001', '2411001');
    final heldByDetailScreen = await studentDevice.createReport(
      categoryId: 'cat_ac',
      categoryName: 'AC & Pendingin Ruangan',
      building: 'Gedung Putih',
      room: 'B-201',
      title: 'AC bocor',
      description: 'Air menetes ke meja.',
    );
    await studentDevice.flushDatabase();

    await adminDevice.login('admin', '123456');
    expect(
      adminDevice.updateReportStatus(
        reportId: heldByDetailScreen.id,
        nextStatus: ReportStatus.diproses,
        note: 'Diteruskan ke teknisi.',
      ),
      isTrue,
    );
    await adminDevice.flushDatabase();

    await techDevice.login('teknisi1', '123456');
    expect(
      techDevice.claimReportByTechnician(
        reportId: heldByDetailScreen.id,
        technicianName: 'Andi',
        note: 'Cek pipa buangan.',
      ),
      isTrue,
    );
    await techDevice.flushDatabase();

    await tester.pump(const Duration(milliseconds: 500));
    await studentDevice.flushDatabase();
    await tester.pump();

    expect(heldByDetailScreen.status, ReportStatus.diproses);
    expect(heldByDetailScreen.assignedTechnician, 'Andi');
    expect(heldByDetailScreen.timeline.length, 3);
    expect(studentDevice.notifications.map((n) => n.title), contains('Teknisi Ditugaskan (${heldByDetailScreen.code})'));

    for (final device in [studentDevice, adminDevice, techDevice]) {
      await device.closeDatabase();
    }
  });

  testWidgets('HP teknisi yang belum refresh tidak menghapus rating dari mahasiswa', (tester) async {
    final server = FakeServer();
    final studentDevice = fakeRepository(server);
    final techDevice = fakeRepository(server);
    final adminDevice = fakeRepository(server);

    await studentDevice.login('2411001', '2411001');
    final report = await studentDevice.createReport(
      categoryId: 'cat_net',
      categoryName: 'Jaringan Wi-Fi & Internet',
      building: 'Gedung Teknik',
      room: 'Lab 2',
      title: 'Wi-Fi putus',
      description: 'Sinyal hilang tiap 5 menit.',
    );
    await studentDevice.flushDatabase();
    await adminDevice.login('admin', '123456');
    adminDevice.updateReportStatus(reportId: report.id, nextStatus: ReportStatus.diproses, note: 'Teruskan.');
    await adminDevice.flushDatabase();

    // Teknisi menaikkan status ke Diperbaiki, lalu HP teknisi kedua memuat data sebelum mahasiswa memberi rating
    await techDevice.login('teknisi1', '123456');
    techDevice.updateReportStatus(reportId: report.id, nextStatus: ReportStatus.diperbaiki, note: 'AP diperiksa.');
    await techDevice.flushDatabase();

    final staleTechDevice = fakeRepository(server);
    await staleTechDevice.login('teknisi1', '123456');

    techDevice.updateReportStatus(reportId: report.id, nextStatus: ReportStatus.selesai, note: 'AP diganti.');
    await techDevice.flushDatabase();

    await studentDevice.refresh();
    expect(
      studentDevice.rateReportByStudent(reportId: report.id, rating: 4, comment: 'Cepat ditanggapi.'),
      isTrue,
    );
    await studentDevice.flushDatabase();

    // HP teknisi yang belum refresh mengirim pembaruan status tanpa menimpa rating mahasiswa
    staleTechDevice.updateReportStatus(reportId: report.id, nextStatus: ReportStatus.selesai, note: 'Konfirmasi ulang.');
    await staleTechDevice.flushDatabase();

    final stored = server.reports.single;
    expect(stored.status, ReportStatus.selesai);
    expect(stored.rating, 4);
    expect(stored.ratingComment, 'Cepat ditanggapi.');
  });

  testWidgets('foto lokal di-upload ke Storage dan path diganti URL', (tester) async {
    final server = FakeServer();
    final repo = fakeRepository(server);
    await repo.login('2411001', '2411001');
    final report = await repo.createReport(
      categoryId: 'cat_elec',
      categoryName: 'Kelistrikan & Lampu',
      building: 'Gedung FEB',
      room: 'Lobi',
      title: 'Lampu kedip',
      description: 'Lampu lobi berkedip terus.',
      photos: ['/data/user/0/cache/scaled_123.jpg', 'assets/images/sample_report.jpg'],
    );
    expect(report.photos, [
      'https://storage.test/report-photos/scaled_123.jpg',
      'assets/images/sample_report.jpg',
    ]);
    repo.logout();

    await repo.login('admin', '123456');
    repo.updateReportStatus(reportId: report.id, nextStatus: ReportStatus.diproses, note: 'Teruskan.');
    repo.logout();
    await repo.login('teknisi1', '123456');
    repo.updateReportStatus(
      reportId: report.id,
      nextStatus: ReportStatus.diperbaiki,
      note: 'Starter lampu diganti.',
      proofPhotoUrl: '/data/user/0/cache/bukti_9.jpg',
    );
    await repo.flushDatabase();

    const proofUrl = 'https://storage.test/report-photos/bukti_9.jpg';
    final refreshed = repo.findReportById(report.id)!;
    expect(refreshed.proofPhotos, [proofUrl]);
    expect(refreshed.timeline.last.proofPhotoUrl, proofUrl);
    final stored = server.reports.single;
    expect(stored.proofPhotos, [proofUrl]);
    expect(stored.timeline.last.proofPhotoUrl, proofUrl);
  });

  testWidgets('tanpa koneksi: login memberi pesan koneksi, laporan tidak dianggap terkirim', (tester) async {
    final server = FakeServer();
    final repo = fakeRepository(server);

    server.offline = true;
    expect(await repo.loginDetailed('2411001', '2411001'), LoginStatus.connectionError);
    expect(repo.isLoggedIn, isFalse);

    server.offline = false;
    expect(await repo.login('2411001', '2411001'), isTrue);

    server.offline = true;
    await expectLater(
      repo.createReport(
        categoryId: 'cat_ac',
        categoryName: 'AC & Pendingin Ruangan',
        building: 'Gedung Putih',
        room: 'B-201',
        title: 'AC mati',
        description: 'Tidak dingin.',
      ),
      throwsException,
    );
    expect(repo.reports, isEmpty);

    // Perubahan biasa tetap tampil, tapi kegagalan simpan dilaporkan ke layar
    repo.markNotificationsAsRead();
    await repo.flushDatabase();
    expect(repo.lastDbError, isNotNull);
  });

  testWidgets('password lama salah tidak mengganti password di server', (tester) async {
    final server = FakeServer();
    final repo = fakeRepository(server);
    await repo.login('2411001', '2411001');

    expect(await repo.changePassword(oldPassword: 'salah123', newPassword: 'BaruSekali1'), isFalse);
    expect(server.passwords['2411001'], '2411001');
    expect(await repo.changePassword(oldPassword: '2411001', newPassword: 'abc'), isFalse);
    expect(await repo.changePassword(oldPassword: '2411001', newPassword: 'BaruSekali1'), isTrue);
    expect(server.passwords['2411001'], 'BaruSekali1');
  });
}
