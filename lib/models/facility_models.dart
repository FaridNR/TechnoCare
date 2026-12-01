import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Helper keamanan password murni Dart (salted iterated SHA-256) tanpa dependensi tambahan.
class PasswordSecurity {
  static const String _prefix = 'sha256';
  static const int _iterations = 1000;

  static String hash(String password) {
    final rng = Random.secure();
    final saltBytes = Uint8List.fromList(List<int>.generate(16, (_) => rng.nextInt(256)));
    final salt = base64UrlEncode(saltBytes);
    final digest = _stretch(password, salt);
    return '$_prefix\$$salt\$$digest';
  }

  static bool isHashed(String value) => value.startsWith('$_prefix\$');

  static bool verify(String plain, String stored) {
    if (!isHashed(stored)) {
      return _constantTimeEquals(plain, stored);
    }
    final parts = stored.split('\$');
    if (parts.length != 3) return false;
    final expected = _stretch(plain, parts[1]);
    return _constantTimeEquals(expected, parts[2]);
  }

  static String _stretch(String password, String salt) {
    var bytes = utf8.encode('$salt:$password');
    for (var i = 0; i < _iterations; i++) {
      bytes = _sha256(bytes);
    }
    return base64UrlEncode(bytes);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static const List<int> _k = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static Uint8List _sha256(List<int> input) {
    int rotr(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);
    final bitLen = input.length * 8;
    final padded = <int>[...input, 0x80];
    while ((padded.length % 64) != 56) {
      padded.add(0);
    }
    for (var s = 56; s >= 0; s -= 8) {
      padded.add((bitLen >> s) & 0xff);
    }

    var h0 = 0x6a09e667, h1 = 0xbb67ae85, h2 = 0x3c6ef372, h3 = 0xa54ff53a;
    var h4 = 0x510e527f, h5 = 0x9b05688c, h6 = 0x1f83d9ab, h7 = 0x5be0cd19;
    final w = List<int>.filled(64, 0);

    for (var i = 0; i < padded.length; i += 64) {
      for (var t = 0; t < 16; t++) {
        final j = i + t * 4;
        w[t] = (padded[j] << 24) | (padded[j + 1] << 16) | (padded[j + 2] << 8) | padded[j + 3];
      }
      for (var t = 16; t < 64; t++) {
        final s0 = rotr(w[t - 15], 7) ^ rotr(w[t - 15], 18) ^ ((w[t - 15] & 0xffffffff) >>> 3);
        final s1 = rotr(w[t - 2], 17) ^ rotr(w[t - 2], 19) ^ ((w[t - 2] & 0xffffffff) >>> 10);
        w[t] = (w[t - 16] + s0 + w[t - 7] + s1) & 0xffffffff;
      }
      var a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
      for (var t = 0; t < 64; t++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (h + s1 + ch + _k[t] + w[t]) & 0xffffffff;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;
        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }
      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    final out = Uint8List(32);
    final hs = [h0, h1, h2, h3, h4, h5, h6, h7];
    for (var i = 0; i < 8; i++) {
      out[i * 4] = (hs[i] >> 24) & 0xff;
      out[i * 4 + 1] = (hs[i] >> 16) & 0xff;
      out[i * 4 + 2] = (hs[i] >> 8) & 0xff;
      out[i * 4 + 3] = hs[i] & 0xff;
    }
    return out;
  }
}

enum UserRole {
  mahasiswa,
  admin,
  teknisi,
}

enum LoginStatus {
  success,
  invalidCredentials,
  lockedOut,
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
  String username; // NIM untuk mahasiswa, username/NIP untuk admin
  String password;
  final UserRole role;
  String name;
  String? nim;
  String? prodi;

  AppUser({
    required this.id,
    required this.username,
    required this.password,
    required this.role,
    required this.name,
    this.nim,
    this.prodi,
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
