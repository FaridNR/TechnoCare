import 'package:flutter/material.dart';

/// Daftar resmi program studi S1 Universitas Mulia.
const List<String> campusProdiList = [
  'S1 Informatika',
  'S1 Sistem Informasi',
  'S1 Teknologi Informasi',
  'S1 Desain Komunikasi Visual',
  'S1 Manajemen',
  'S1 Akuntansi',
  'S1 Farmasi',
  'S1 PG-PAUD',
  'S1 Hukum',
  'S1 Teknik Industri',
  'S1 Teknik Sipil',
  'S1 Teknologi Pangan dan Hasil Pertanian',
];

enum UserRole {
  mahasiswa,
  admin,
  teknisi,
}

enum LoginStatus {
  success,
  invalidCredentials,
  invalidDomain,
  emailNotConfirmed,
  lockedOut,
  connectionError,
}

enum ReportStatus {
  dilaporkan,
  diproses,
  diperbaiki,
  selesai,
  ditolak,
}

extension ReportStatusExtension on ReportStatus {
  String get label {
    switch (this) {
      case ReportStatus.dilaporkan:
        return 'Dilaporkan';
      case ReportStatus.diproses:
        return 'Diproses';
      case ReportStatus.diperbaiki:
        return 'Diperbaiki';
      case ReportStatus.selesai:
        return 'Selesai';
      case ReportStatus.ditolak:
        return 'Ditolak';
    }
  }

  Color get color {
    switch (this) {
      case ReportStatus.dilaporkan:
        return const Color(0xFF475569); // Slate >= 4.5:1 on container
      case ReportStatus.diproses:
        return const Color(0xFF2563EB); // Royal Blue PRD
      case ReportStatus.diperbaiki:
        return const Color(0xFFB45309); // High-contrast amber >= 4.5:1 on container
      case ReportStatus.selesai:
        return const Color(0xFF15803D); // Emerald Green PRD
      case ReportStatus.ditolak:
        return const Color(0xFFDC2626); // Crimson Red
    }
  }

  Color get containerColor {
    switch (this) {
      case ReportStatus.dilaporkan:
        return const Color(0xFFF1F5F9);
      case ReportStatus.diproses:
        return const Color(0xFFDBEAFE);
      case ReportStatus.diperbaiki:
        return const Color(0xFFFEF3C7);
      case ReportStatus.selesai:
        return const Color(0xFFDCFCE7);
      case ReportStatus.ditolak:
        return const Color(0xFFFEE2E2);
    }
  }

  IconData get icon {
    switch (this) {
      case ReportStatus.dilaporkan:
        return Icons.inbox_outlined;
      case ReportStatus.diproses:
        return Icons.engineering_outlined;
      case ReportStatus.diperbaiki:
        return Icons.build_circle_outlined;
      case ReportStatus.selesai:
        return Icons.check_circle_outline;
      case ReportStatus.ditolak:
        return Icons.cancel_outlined;
    }
  }
}

class AppUser {
  final String id;
  String username; // NIM untuk mahasiswa, username/NIP untuk admin & teknisi
  final UserRole role;
  String name;
  String? nim;
  String? prodi;
  String? email;
  String? phone;

  AppUser({
    required this.id,
    required this.username,
    required this.role,
    required this.name,
    this.nim,
    this.prodi,
    this.email,
    this.phone,
  });

  bool get isMahasiswa => role == UserRole.mahasiswa;
  bool get isAdmin => role == UserRole.admin;
  bool get isTeknisi => role == UserRole.teknisi;
}

class FacilityCategory {
  final String id;
  final String name;
  final IconData icon;

  const FacilityCategory({
    required this.id,
    required this.name,
    required this.icon,
  });
}

class ReportTimelineEntry {
  final ReportStatus status;
  final String actor;
  final String role;
  final String note;
  final DateTime timestamp;
  final String? proofPhotoUrl;

  const ReportTimelineEntry({
    required this.status,
    required this.actor,
    required this.role,
    required this.note,
    required this.timestamp,
    this.proofPhotoUrl,
  });
}

class FacilityReport {
  final String id;
  final String code; // Contoh: LP-2026-0001
  String reporterName;
  final String reporterNim;
  final String categoryId;
  String categoryName;
  String building; // Gedung Putih, Gedung Chengho, Gedung FEB, Gedung Teknik, Domain Radio
  final String room; // Deskripsi bebas ruangan / area
  final String title;
  final String description;
  ReportStatus status;
  bool isStudentConfirmed;
  String? assignedTechnician;
  final List<String> photos;
  final List<String> proofPhotos;
  final DateTime createdAt;
  DateTime updatedAt;
  DateTime? resolvedAt;
  final List<ReportTimelineEntry> timeline;
  int? rating;
  String? ratingComment;
  int meTooCount;
  final List<String> supporterNims;

  FacilityReport({
    required this.id,
    required this.code,
    required this.reporterName,
    required this.reporterNim,
    required this.categoryId,
    required this.categoryName,
    required this.building,
    required this.room,
    required this.title,
    required this.description,
    this.status = ReportStatus.dilaporkan,
    this.isStudentConfirmed = false,
    this.assignedTechnician,
    List<String>? photos,
    List<String>? proofPhotos,
    required this.createdAt,
    required this.updatedAt,
    this.resolvedAt,
    required this.timeline,
    this.rating,
    this.ratingComment,
    this.meTooCount = 1,
    List<String>? supporterNims,
  })  : photos = photos != null ? List<String>.from(photos) : <String>[],
        proofPhotos = proofPhotos != null ? List<String>.from(proofPhotos) : <String>[],
        supporterNims = supporterNims != null ? List<String>.from(supporterNims) : <String>[];

  String get locationString => '$building - $room';

  bool get isWaitingStudentConfirmation =>
      status == ReportStatus.selesai && !isStudentConfirmed;

  bool get isTrulyCompleted =>
      status == ReportStatus.selesai && isStudentConfirmed;

  bool get isCancelledByStudent =>
      status == ReportStatus.ditolak &&
      timeline.any((t) => t.status == ReportStatus.ditolak && t.role == 'Mahasiswa Pelapor');

  /// Menyalin data terbaru dari server ke objek ini, supaya layar yang
  /// memegang referensi laporan ikut melihat perubahan dari HP lain.
  void syncFrom(FacilityReport latest) {
    reporterName = latest.reporterName;
    categoryName = latest.categoryName;
    building = latest.building;
    status = latest.status;
    isStudentConfirmed = latest.isStudentConfirmed;
    assignedTechnician = latest.assignedTechnician;
    updatedAt = latest.updatedAt;
    resolvedAt = latest.resolvedAt;
    rating = latest.rating;
    ratingComment = latest.ratingComment;
    meTooCount = latest.meTooCount;
    photos
      ..clear()
      ..addAll(latest.photos);
    proofPhotos
      ..clear()
      ..addAll(latest.proofPhotos);
    timeline
      ..clear()
      ..addAll(latest.timeline);
    supporterNims
      ..clear()
      ..addAll(latest.supporterNims);
  }
}

class InAppNotification {
  final String id;
  final String reportCode;
  final String title;
  final String message;
  final DateTime timestamp;
  final String recipientScope; // 'admin', 'nim:<nim>', atau 'all'
  bool isRead;
  bool isPopupShown;

  InAppNotification({
    required this.id,
    required this.reportCode,
    required this.title,
    required this.message,
    required this.timestamp,
    this.recipientScope = 'all',
    this.isRead = false,
    this.isPopupShown = false,
  });
}
