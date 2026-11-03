import 'package:flutter/material.dart';

enum UserRole {
  mahasiswa,
  admin,
}

enum LoginStatus {
  success,
  nimSalah,
  passwordSalah,
}

enum ReportStatus {
  dilaporkan,
  diproses,
  diperbaiki,
  selesai,
  ditolak,
}

enum ReportPriority {
  darurat,
  tinggi,
  sedang,
  rendah,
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
        return const Color(0xFF64748B); // Slate / Abu-abu PRD
      case ReportStatus.diproses:
        return const Color(0xFF2563EB); // Royal Blue PRD
      case ReportStatus.diperbaiki:
        return const Color(0xFFD97706); // Warm Amber / Orange PRD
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

extension ReportPriorityExtension on ReportPriority {
  // Hanya tingkatan saja, estimasi waktu dihapus sesuai instruksi
  String get label {
    switch (this) {
      case ReportPriority.darurat:
        return 'Darurat';
      case ReportPriority.tinggi:
        return 'Tinggi';
      case ReportPriority.sedang:
        return 'Sedang';
      case ReportPriority.rendah:
        return 'Rendah';
    }
  }

  Color get color {
    switch (this) {
      case ReportPriority.darurat:
        return const Color(0xFFDC2626);
      case ReportPriority.tinggi:
        return const Color(0xFFEA580C);
      case ReportPriority.sedang:
        return const Color(0xFFD97706);
      case ReportPriority.rendah:
        return const Color(0xFF475569);
    }
  }
}

class AppUser {
  final String id;
  String username; // NIM untuk mahasiswa, username/NIP untuk admin
  String password;
  final UserRole role;
  String name;
  String? nim;
  String? kelas;
  String? prodi;

  AppUser({
    required this.id,
    required this.username,
    required this.password,
    required this.role,
    required this.name,
    this.nim,
    this.kelas,
    this.prodi,
  });

  bool get isMahasiswa => role == UserRole.mahasiswa;
  bool get isAdmin => role == UserRole.admin;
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
  final String reporterName;
  final String reporterNim;
  final String categoryId;
  final String categoryName;
  final String building; // Gedung Putih, Gedung Chengho, Gedung FEB, Gedung Teknik, Domain Radio
  final String room; // Deskripsi bebas ruangan / area
  final String title;
  final String description;
  ReportPriority priority;
  ReportStatus status;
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
    this.priority = ReportPriority.sedang,
    this.status = ReportStatus.dilaporkan,
    this.assignedTechnician,
    this.photos = const [],
    this.proofPhotos = const [],
    required this.createdAt,
    required this.updatedAt,
    this.resolvedAt,
    required this.timeline,
    this.rating,
    this.ratingComment,
    this.meTooCount = 1,
  });

  String get locationString => '$building - $room';
}

class InAppNotification {
  final String id;
  final String reportCode;
  final String title;
  final String message;
  final DateTime timestamp;
  bool isRead;

  InAppNotification({
    required this.id,
    required this.reportCode,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
  });
}
