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
        username: '112233',
        password: PasswordSecurity.hash('123456'),
        role: UserRole.admin,
        name: 'Admin Sarpras',
      ),
      AppUser(
        id: 'u_farid',
        username: '2411001',
        password: PasswordSecurity.hash('2411001'),
        role: UserRole.mahasiswa,
        name: 'Farid Noor Rahman',
        nim: '2411001',
        prodi: 'S1 Informatika',
      ),
      AppUser(
        id: 'u_teknisi',
        username: '445566',
        password: PasswordSecurity.hash('123456'),
        role: UserRole.teknisi,
        name: 'Teknisi Sarpras',
        prodi: 'Umum & Multi-Bidang',
      ),
    ];
  }

  static List<FacilityReport> initialReports() {
    return [];
  }

  static List<InAppNotification> initialNotifications() {
    return [];
  }
}
