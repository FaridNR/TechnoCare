import 'package:flutter/material.dart';
import '../models/facility_models.dart';

class FacilityMockData {
  static const List<FacilityCategory> categories = [
    FacilityCategory(
      id: 'cat_ac',
      name: 'AC & Pendingin Ruangan',
      icon: Icons.ac_unit,
      defaultSla: '1 Hari Kerja',
    ),
    FacilityCategory(
      id: 'cat_net',
      name: 'Jaringan Wi-Fi & Internet',
      icon: Icons.wifi,
      defaultSla: '4 Jam Kerja',
    ),
    FacilityCategory(
      id: 'cat_elec',
      name: 'Kelistrikan & Lampu',
      icon: Icons.lightbulb_outline,
      defaultSla: '4 Jam Kerja',
    ),
    FacilityCategory(
      id: 'cat_proj',
      name: 'Proyektor & Sound System',
      icon: Icons.videocam_outlined,
      defaultSla: '4 Jam Kerja',
    ),
    FacilityCategory(
      id: 'cat_furn',
      name: 'Furnitur, Kursi & Meja',
      icon: Icons.chair_outlined,
      defaultSla: '5 Hari Kerja',
    ),
    FacilityCategory(
      id: 'cat_sani',
      name: 'Sanitasi & Toilet',
      icon: Icons.water_drop_outlined,
      defaultSla: '1 Hari Kerja',
    ),
    FacilityCategory(
      id: 'cat_bldg',
      name: 'Pintu, Jendela & Plafon',
      icon: Icons.door_front_door_outlined,
      defaultSla: '3 Hari Kerja',
    ),
    FacilityCategory(
      id: 'cat_clean',
      name: 'Kebersihan & Fasilitas Umum',
      icon: Icons.cleaning_services_outlined,
      defaultSla: '1 Hari Kerja',
    ),
  ];

  static const Map<String, Map<int, List<String>>> universityLocations = {
    'Gedung Cheng Ho (FIKOM)': {
      1: ['Posko Keamanan & Info', 'Ruang Tata Usaha FIKOM', 'Lab Komputer A', 'Toilet Lt. 1'],
      2: ['Lab Jaringan Komputer', 'Lab Rekayasa Perangkat Lunak', 'Ruang Dosen FIKOM', 'Ruang Kelas CH-201', 'Ruang Kelas CH-202'],
      3: ['Aula Teater Cheng Ho', 'Lab Multimedia & Grafis', 'Ruang Kelas CH-301', 'Ruang Kelas CH-302'],
    },
    'Gedung Utama (Rektorat)': {
      1: ['Lobby Rektorat & Informasi', 'Biro Administrasi Akademik (BAA)', 'Klinik & Pos Medis Kampus UM'],
      2: ['Ruang Rapat Pimpinan', 'Ruang Konseling & Bimbingan Mahasiswa', 'Sekretariat Satgas PPKS'],
    },
    'Gedung Putih (Gedung B)': {
      1: ['Perpustakaan Pusat UM', 'Ruang Baca & E-Library', 'Ruang Kelas B-101'],
      2: ['Ruang Kelas B-201', 'Ruang Kelas B-202', 'Ruang Kelas B-203', 'Ruang Kelas B-204'],
      3: ['Ruang Kelas B-301', 'Ruang Kelas B-302', 'Studio Kreatif Mahasiswa'],
    },
    'Area Terbuka & Parkir': {
      1: ['Area Parkir Barat Gedung Utama', 'Area Parkir Timur Gedung Cheng Ho', 'Kantin Kampus Outdoor', 'Gazebo Diskusi Mahasiswa'],
    },
  };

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
        building: 'Gedung Cheng Ho (FIKOM)',
        floor: 2,
        room: 'Lab Jaringan Komputer',
        title: 'AC sisi barat hanya mengeluarkan angin hangat',
        description: 'AC unit nomor 2 di Lab Jaringan tidak dingin sejak pagi. Suhu ruangan panas saat praktikum berlangsung dan kipas indoor berbunyi bising.',
        priority: ReportPriority.sedang,
        status: ReportStatus.diproses,
        assignedTechnician: 'Pak Bambang (Teknisi HVAC Sarpras)',
        photos: ['assets/images/sample_ac.jpg'],
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
        updatedAt: now.subtract(const Duration(hours: 5)),
        meTooCount: 4,
        timeline: [
          ReportTimelineEntry(
            status: ReportStatus.dilaporkan,
            actor: 'Farid Noor Rahman (Mahasiswa)',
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
        building: 'Gedung Putih (Gedung B)',
        floor: 2,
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
            actor: 'Aulia Ainun Najwa (Mahasiswa)',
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
            note: 'Penggantian kabel HDMI tanam dan pembersihan kipas proyektor selesai dilakukan. Proyektor telah dites menyala normal selama 30 menit.',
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
        building: 'Gedung Cheng Ho (FIKOM)',
        floor: 3,
        room: 'Ruang Kelas CH-301',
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
        ratingComment: 'Terima kasih tim IT, Wi-Fi langsung lancar kembali sebelum jam perkuliahan siang dimulai!',
        timeline: [
          ReportTimelineEntry(
            status: ReportStatus.dilaporkan,
            actor: 'Farid Noor Rahman',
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
            actor: 'Farid Noor Rahman',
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
        building: 'Area Terbuka & Parkir',
        floor: 1,
        room: 'Area Parkir Barat Gedung Utama',
        title: 'Lampu penerangan parkir barat padam di malam hari',
        description: 'Dua tiang lampu LED di jalur keluar parkir barat tidak menyala, area cukup gelap dan rawan tersandung saat pulang kuliah malam.',
        priority: ReportPriority.sedang,
        status: ReportStatus.dilaporkan,
        photos: [],
        createdAt: now.subtract(const Duration(hours: 3)),
        updatedAt: now.subtract(const Duration(hours: 3)),
        meTooCount: 2,
        timeline: [
          ReportTimelineEntry(
            status: ReportStatus.dilaporkan,
            actor: 'Reva Al Deedat',
            role: 'Pelapor',
            note: 'Laporan baru diterima oleh sistem, menunggu verifikasi petugas sarana-prasarana.',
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
