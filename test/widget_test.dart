import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_care/main.dart';

void main() {
  testWidgets('CampusCare UM Auth & Role navigation smoke test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    // Default session sudah login sebagai Farid (Mahasiswa)
    expect(find.text('CampusCare'), findsOneWidget);
    expect(find.text('Farid Noor Rahman'), findsOneWidget);
    expect(find.text('Laporkan Kerusakan Fasilitas'), findsOneWidget);

    // Buka tab Panduan (Pastikan kontak cepat sarpras sudah dihapus)
    await tester.tap(find.text('Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Alur Monitoring Fasilitas Kampus'), findsOneWidget);
    expect(find.text('Posko Keamanan & Satpam UM'), findsNothing); // Kontak cepat telah dihapus

    // Buka tab Profil
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Password Akun'), findsOneWidget);
    expect(find.text('Password Saat Ini'), findsOneWidget);

    // Logout
    await tester.tap(find.text('Keluar dari Akun (Logout)'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Logout'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    // Verifikasi kembali ke Halaman Login
    expect(find.text('Monitoring Fasilitas Universitas Mulia'), findsOneWidget);
    expect(find.text('Masuk ke Sistem'), findsOneWidget);

    // Login sebagai Admin Sarpras via Quick Chip (Satu Form Login Tunggal)
    await tester.tap(find.widgetWithText(ActionChip, 'Admin Sarpras'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk ke Sistem'));
    await tester.pumpAndSettle();

    // Verifikasi Dashboard Admin
    expect(find.text('Antrian Sarpras UM'), findsOneWidget);
    expect(find.text('Perbarui Status'), findsWidgets);

    // Buka Modal Perbarui Status langsung dari Antrian Admin
    await tester.tap(find.text('Perbarui Status').first);
    await tester.pumpAndSettle();
    expect(find.text('Pilih Status Baru'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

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

    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    expect(find.text('CampusCare'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
