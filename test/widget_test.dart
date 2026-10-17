import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_care/main.dart';

void main() {
  testWidgets('CampusCare UM Monitoring Fasilitas smoke test and navigation', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    // Verify Title & UM Branding
    expect(find.text('Monitoring Fasilitas'), findsOneWidget);
    expect(find.text('Universitas Mulia Balikpapan'), findsOneWidget);
    expect(find.text('Farid Noor Rahman'), findsOneWidget);
    expect(find.text('Laporkan Kerusakan Fasilitas'), findsOneWidget);

    // Tab Laporan Saya
    await tester.tap(find.text('Laporan Saya'));
    await tester.pumpAndSettle();
    expect(find.text('Semua Status'), findsOneWidget);

    // Tab Panduan
    await tester.tap(find.text('Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Alur Pelaporan Fasilitas Kampus'), findsOneWidget);

    // Ganti Role ke Admin Sarpras via ActionChip
    await tester.tap(find.text('Mahasiswa'));
    await tester.pumpAndSettle();

    // Pilih Opsi Admin di BottomSheet
    expect(find.text('Admin Unit Fasilitas & Sarpras'), findsOneWidget);
    await tester.tap(find.text('Admin Unit Fasilitas & Sarpras'));
    await tester.pumpAndSettle();

    // Verifikasi tampilan Admin Sarpras
    expect(find.text('Antrian Masuk'), findsOneWidget);
    expect(find.text('Statistik SLA'), findsOneWidget);
    expect(find.text('Master Data'), findsOneWidget);

    // Tab Statistik SLA
    await tester.tap(find.text('Statistik SLA'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik & Kinerja Sarpras'), findsOneWidget);
    expect(find.text('Ekspor Rekap Laporan (.CSV)'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('Responsive ultra-compact 320px viewport zero overflow test', (WidgetTester tester) async {
    // Ultra-compact 320x568 (iPhone SE 1st gen)
    tester.view.physicalSize = const Size(320 * 2, 568 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    // Pastikan tidak ada RenderFlex overflow
    expect(find.text('Monitoring Fasilitas'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
