import 'package:flutter/material.dart';
import '../models/facility_models.dart';

class FacilityMockData {
  // 5 Gedung Resmi sesuai arahan user
  static const List<String> buildings = [
    'Gedung Putih',
    'Gedung Chengho',
    'Gedung FEB',
    'Gedung Teknik',
    'Domain Radio',
  ];

  static const List<FacilityCategory> categories = [
    FacilityCategory(
      id: 'cat_ac',
      name: 'AC & Pendingin Ruangan',
      icon: Icons.ac_unit,
    ),
    FacilityCategory(
      id: 'cat_net',
      name: 'Jaringan Wi-Fi & Internet',
      icon: Icons.wifi,
    ),
    FacilityCategory(
      id: 'cat_elec',
      name: 'Kelistrikan & Lampu',
      icon: Icons.lightbulb_outline,
    ),
    FacilityCategory(
      id: 'cat_proj',
      name: 'Proyektor & Sound System',
      icon: Icons.videocam_outlined,
    ),
    FacilityCategory(
      id: 'cat_furn',
      name: 'Furnitur, Kursi & Meja',
      icon: Icons.chair_outlined,
    ),
    FacilityCategory(
      id: 'cat_sani',
      name: 'Sanitasi & Toilet',
      icon: Icons.water_drop_outlined,
    ),
    FacilityCategory(
      id: 'cat_bldg',
      name: 'Pintu, Jendela & Plafon',
      icon: Icons.door_front_door_outlined,
    ),
    FacilityCategory(
      id: 'cat_clean',
      name: 'Kebersihan & Fasilitas Umum',
      icon: Icons.cleaning_services_outlined,
    ),
  ];

  static List<AppUser> initialUsers() {
    return [
      AppUser(
        id: 'u_admin',
        username: 'admin',
        password: 'admin',
        role: UserRole.admin,
        name: 'Pak Dedi Kurniawan',
      ),
      AppUser(
        id: 'u_farid',
        username: '2411001',
        password: '2411001',
        role: UserRole.mahasiswa,
        name: 'Farid Noor Rahman',
        nim: '2411001',
        kelas: 'IFB5J',
        prodi: 'S1 Informatika',
      ),
      AppUser(
        id: 'u_reva',
        username: '2411003',
        password: '2411003',
        role: UserRole.mahasiswa,
        name: 'Reva Al Deedat',
        nim: '2411003',
        kelas: 'IFB5B',
        prodi: 'S1 Informatika',
      ),
      AppUser(
        id: 'u_aulia',
        username: '2411015',
        password: '2411015',
        role: UserRole.mahasiswa,
        name: 'Aulia Ainun Najwa',
        nim: '2411015',
        kelas: 'SA3A',
        prodi: 'S1 Sastra Inggris',
      ),
    ];
  }

  static List<FacilityReport> initialReports() {
    final now = DateTime.now();

    return [
      FacilityReport(
        id: '1',
        code: 'LP-2026-0001',
        reporterName: 'Farid Noor Rahman',
        reporterNim: '2411001',
        categoryId: 'cat_ac',
        categoryName: 'AC & Pendingin Ruangan',
        building: 'Gedung Chengho',
        room: 'Lab Jaringan Komputer Lt. 2',
        title: 'AC sisi barat hanya mengeluarkan angin hangat',
        description: 'AC unit nomor 2 di Lab Jaringan tidak dingin sejak pagi. Suhu ruangan panas saat praktikum berlangsung dan kipas indoor berbunyi bising.',
        priority: ReportPriority.sedang,
        status: ReportStatus.diproses,
        assignedTechnician: 'Pak Bambang (Teknisi HVAC)',
        photos: ['assets/images/sample_ac.jpg'],
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
        updatedAt: now.subtract(const Duration(hours: 5)),
        meTooCount: 4,
        timeline: [
          ReportTimelineEntry(
            status: ReportStatus.dilaporkan,
            actor: 'Farid Noor Rahman (2411001)',
            role: 'Pelapor',
            note: 'Laporan kerusakan AC berhasil dikirim melalui aplikasi.',
            timestamp: now.subtract(const Duration(days: 1, hours: 3)),
          ),
          ReportTimelineEntry(
            status: ReportStatus.diproses,
            actor: 'Pak Dedi Kurniawan (Admin Sarpras UM)',
            role: 'Admin Sarpras',
            note: 'Laporan diverifikasi. Ditugaskan ke teknisi AC Pak Bambang untuk pengecekan freon dan filter.',
            timestamp: now.subtract(const Duration(hours: 5)),
          ),
        ],
      ),
      FacilityReport(
        id: '2',
        code: 'LP-2026-0002',
        reporterName: 'Aulia Ainun Najwa',
        reporterNim: '2411015',
        categoryId: 'cat_proj',
        categoryName: 'Proyektor & Sound System',
        building: 'Gedung Putih',
        room: 'Ruang Kelas B-204',
        title: 'Proyektor LCD berkedip dan lampu indikator merah',
        description: 'Proyektor mati otomatis setiap 5 menit pemakaian. Dosen tidak dapat menampilkan materi perkuliahan secara optimal.',
        priority: ReportPriority.tinggi,
        status: ReportStatus.diperbaiki,
        assignedTechnician: 'Mas Hendra (Teknisi AV & Multimedia)',
        photos: ['assets/images/sample_projector.jpg'],
        proofPhotos: ['assets/images/sample_projector_fixed.jpg'],
        createdAt: now.subtract(const Duration(days: 2, hours: 8)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        meTooCount: 6,
        timeline: [
          ReportTimelineEntry(
            status: ReportStatus.dilaporkan,
            actor: 'Aulia Ainun Najwa (2411015)',
            role: 'Pelapor',
            note: 'Laporan proyektor berkedip di B-204 dibuat.',
            timestamp: now.subtract(const Duration(days: 2, hours: 8)),
          ),
          ReportTimelineEntry(
            status: ReportStatus.diproses,
            actor: 'Pak Dedi Kurniawan (Admin Sarpras UM)',
            role: 'Admin Sarpras',
            note: 'Prioritas Tinggi karena mengganggu jalannya perkuliahan tatap muka. Ditugaskan ke Mas Hendra.',
            timestamp: now.subtract(const Duration(days: 1, hours: 6)),
          ),
          ReportTimelineEntry(
            status: ReportStatus.diperbaiki,
            actor: 'Mas Hendra (Teknisi AV)',
            role: 'Teknisi',
            note: 'Penggantian kabel HDMI tanam dan pembersihan kipas proyektor selesai dilakukan. Proyektor telah dites menyala normal.',
            timestamp: now.subtract(const Duration(hours: 2)),
            proofPhotoUrl: 'assets/images/sample_projector_fixed.jpg',
          ),
        ],
      ),
      FacilityReport(
        id: '3',
        code: 'LP-2026-0003',
        reporterName: 'Farid Noor Rahman',
        reporterNim: '2411001',
        categoryId: 'cat_net',
        categoryName: 'Jaringan Wi-Fi & Internet',
        building: 'Gedung Teknik',
        room: 'Ruang Laboratorium Hardware & Robotika',
        title: 'Access Point Wi-Fi @Mulia-Student tidak dapat IP',
        description: 'Koneksi Wi-Fi stuck di obtaining IP address saat mahasiswa hendak presensi online dan ujian kuis.',
        priority: ReportPriority.tinggi,
        status: ReportStatus.selesai,
        assignedTechnician: 'Tim NOC PTIK Universitas Mulia',
        photos: [],
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 3)),
        resolvedAt: now.subtract(const Duration(days: 3)),
        meTooCount: 8,
        rating: 5,
        ratingComment: 'Terima kasih tim IT, Wi-Fi langsung lancar kembali sebelum jam perkuliahan dimulai!',
        timeline: [
          ReportTimelineEntry(
            status: ReportStatus.dilaporkan,
            actor: 'Farid Noor Rahman (2411001)',
            role: 'Pelapor',
            note: 'Laporan kendala jaringan dikirim.',
            timestamp: now.subtract(const Duration(days: 4)),
          ),
          ReportTimelineEntry(
            status: ReportStatus.diproses,
            actor: 'Admin Sarpras & PTIK',
            role: 'Admin',
            note: 'Pengecekan pool DHCP server pada vlan mahasiswa.',
            timestamp: now.subtract(const Duration(days: 3, hours: 18)),
          ),
          ReportTimelineEntry(
            status: ReportStatus.diperbaiki,
            actor: 'Tim Jaringan PTIK UM',
            role: 'Teknisi',
            note: 'Restart access point dan penambahan lease time IP pool berhasil.',
            timestamp: now.subtract(const Duration(days: 3, hours: 14)),
          ),
          ReportTimelineEntry(
            status: ReportStatus.selesai,
            actor: 'Farid Noor Rahman (2411001)',
            role: 'Pelapor',
            note: 'Mahasiswa mengonfirmasi perbaikan selesai dengan rating 5 bintang.',
            timestamp: now.subtract(const Duration(days: 3)),
          ),
        ],
      ),
      FacilityReport(
        id: '4',
        code: 'LP-2026-0004',
        reporterName: 'Reva Al Deedat',
        reporterNim: '2411003',
        categoryId: 'cat_elec',
        categoryName: 'Kelistrikan & Lampu',
        building: 'Domain Radio',
        room: 'Studio Siaran Utama',
        title: 'Stop kontak panel audio mengeluarkan percikan kecil',
        description: 'Stop kontak di sebelah mixer audio longgar dan berbunyi mendesis saat kabel mic dicolokkan.',
        priority: ReportPriority.darurat,
        status: ReportStatus.dilaporkan,
        photos: [],
        createdAt: now.subtract(const Duration(hours: 3)),
        updatedAt: now.subtract(const Duration(hours: 3)),
        meTooCount: 2,
        timeline: [
          ReportTimelineEntry(
            status: ReportStatus.dilaporkan,
            actor: 'Reva Al Deedat (2411003)',
            role: 'Pelapor',
            note: 'Laporan baru diterima oleh sistem, menunggu verifikasi petugas sarpras.',
            timestamp: now.subtract(const Duration(hours: 3)),
          ),
        ],
      ),
    ];
  }

  static List<InAppNotification> initialNotifications() {
    final now = DateTime.now();
    return [
      InAppNotification(
        id: 'n1',
        reportCode: 'LP-2026-0002',
        title: 'Perbaikan Selesai di Lapangan',
        message: 'Laporan LP-2026-0002 (Proyektor B-204) telah selesai diperbaiki teknisi. Silakan cek dan konfirmasi.',
        timestamp: now.subtract(const Duration(hours: 2)),
      ),
      InAppNotification(
        id: 'n2',
        reportCode: 'LP-2026-0001',
        title: 'Status Laporan Diproses',
        message: 'Laporan LP-2026-0001 (AC Lab Jaringan) telah diverifikasi dan ditugaskan ke Teknisi Pak Bambang.',
        timestamp: now.subtract(const Duration(hours: 5)),
      ),
    ];
  }
}
