import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_care/main.dart';

void main() {
  testWidgets('CampusCare app renders smoke test and navigation test', (WidgetTester tester) async {
    // Standard mobile viewport
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    // Verify Title & Home Elements
    expect(find.text('CampusCare'), findsOneWidget);
    expect(find.text('Universitas Mulia Balikpapan'), findsOneWidget);
    expect(find.text('Butuh Bantuan Darurat?'), findsOneWidget);

    // Switch to Layanan tab
    await tester.tap(find.text('Layanan'));
    await tester.pumpAndSettle();
    expect(find.text('Layanan & Pendampingan'), findsOneWidget);
    expect(find.text('Semua Layanan'), findsOneWidget);

    // Switch to Lapor tab
    await tester.tap(find.text('Lapor'));
    await tester.pumpAndSettle();
    expect(find.text('Lapor Insiden Kampus'), findsOneWidget);
    expect(find.text('Kirim Laporan'), findsOneWidget);

    // Switch to Darurat tab
    await tester.tap(find.text('Darurat'));
    await tester.pumpAndSettle();
    expect(find.text('Kontak Tanggap Darurat'), findsOneWidget);
    expect(find.text('Pos Pengamanan & Satpam UM'), findsOneWidget);

    // Reset view
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('Responsive ultra-compact 320px viewport overflow test', (WidgetTester tester) async {
    // Ultra-compact 320x568 (iPhone SE 1st gen)
    tester.view.physicalSize = const Size(320 * 2, 568 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    // Verify home rendered without any RenderFlex overflow
    expect(find.text('CampusCare'), findsOneWidget);

    // Reset view
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
