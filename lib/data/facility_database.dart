import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/facility_models.dart';

/// Domain email resmi kampus yang diizinkan untuk pendaftaran & login email mahasiswa.
const String studentEmailDomain = 'students.universitasmulia.ac.id';

/// Deep link untuk tautan reset password di aplikasi Android/iOS.
const String resetPasswordMobileRedirectUrl = 'technocare://reset-callback';

final RegExp _campusStudentEmailRegex = RegExp(
  r'^[a-z0-9._+-]+@students\.universitasmulia\.ac\.id$',
);

/// Validasi apakah alamat email merupakan email resmi mahasiswa Universitas Mulia.
bool isCampusStudentEmail(String email) {
  final clean = email.trim().toLowerCase();
  return clean.length <= 150 && _campusStudentEmailRegex.hasMatch(clean);
}

/// Batas minimal panjang password TechnoCare (standar keamanan OWASP/NIST).
const int minPasswordLength = 8;

const String _photoBucket = 'report-photos';

class FacilityDatabaseSnapshot {
  final List<AppUser> users;
  final List<String> buildings;
  final List<FacilityCategory> categories;
  final List<FacilityReport> reports;
  final List<InAppNotification> notifications;

  const FacilityDatabaseSnapshot({
    required this.users,
    required this.buildings,
    required this.categories,
    required this.reports,
    required this.notifications,
  });
}

/// Pesan error dari server yang aman ditampilkan ke pengguna.
class BackendException implements Exception {
  final String message;
  const BackendException(this.message);

  @override
  String toString() => message;
}

/// Kesalahan autentikasi spesifik (domain email non-kampus atau akun belum verifikasi OTP).
class AuthFailureException implements Exception {
  final LoginStatus status;
  final String message;
  const AuthFailureException(this.status, this.message);

  @override
  String toString() => message;
}

/// Akses data TechnoCare ke Supabase: Auth, tabel Postgres, Storage, dan Realtime.
class FacilityDatabase {
  FacilityDatabase({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  RealtimeChannel? _channel;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  static const Map<String, IconData> categoryIcons = {
    'ac_unit': Icons.ac_unit,
    'wifi': Icons.wifi,
    'lightbulb_outline': Icons.lightbulb_outline,
    'videocam_outlined': Icons.videocam_outlined,
    'chair_outlined': Icons.chair_outlined,
    'water_drop_outlined': Icons.water_drop_outlined,
    'door_front_door_outlined': Icons.door_front_door_outlined,
    'cleaning_services_outlined': Icons.cleaning_services_outlined,
    'electrical_services_rounded': Icons.electrical_services_rounded,
    'laptop_chromebook_rounded': Icons.laptop_chromebook_rounded,
    'desk_rounded': Icons.desk_rounded,
    'elevator_rounded': Icons.elevator_rounded,
    'build_circle_outlined': Icons.build_circle_outlined,
    'category_outlined': Icons.category_outlined,
  };

  static IconData iconFromKey(String key) => categoryIcons[key] ?? Icons.category_outlined;

  static String keyFromIcon(IconData icon) {
    for (final entry in categoryIcons.entries) {
      if (entry.value.codePoint == icon.codePoint) return entry.key;
    }
    return 'category_outlined';
  }

  // Auth

  bool get hasSession => _client.auth.currentSession != null;

  /// Mengembalikan id akun jika Email/NIM/ID dan password cocok, null jika salah.
  /// Melempar [AuthFailureException] untuk domain tidak diizinkan / belum verifikasi OTP,
  /// dan error jaringan lainnya supaya bisa dibedakan dari password salah.
  Future<String?> signIn(String identifier, String password) async {
    final clean = identifier.trim();
    if (clean.contains('@') && !isCampusStudentEmail(clean)) {
      throw const AuthFailureException(
        LoginStatus.invalidDomain,
        'Login dengan email hanya diizinkan menggunakan @$studentEmailDomain.',
      );
    }

    try {
      final res = await _client.functions.invoke(
        'auth-login',
        body: {
          'identifier': clean.contains('@') ? clean.toLowerCase() : clean,
          'password': password,
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      final refreshToken = data['refresh_token'] as String?;
      final userId = data['user_id'] as String?;
      if (refreshToken == null || userId == null) return null;
      await _client.auth.setSession(refreshToken);
      return userId;
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map) {
        final code = details['error']?.toString();
        final message = details['message']?.toString() ?? 'Email/NIM atau password salah.';
        if (code == 'invalid_credentials') return null;
        if (code == 'rate_limited' || e.status == 429) {
          throw AuthFailureException(LoginStatus.lockedOut, message);
        }
        if (code == 'invalid_domain') {
          throw AuthFailureException(LoginStatus.invalidDomain, message);
        }
        if (code == 'email_not_confirmed') {
          throw AuthFailureException(LoginStatus.emailNotConfirmed, message);
        }
      }
      if (e.status == 429) {
        throw const AuthFailureException(
          LoginStatus.lockedOut,
          'Terlalu banyak percobaan gagal. Coba lagi beberapa saat lagi.',
        );
      }
      rethrow;
    }
  }

  /// Mengirim kode OTP verifikasi ke email kampus sebelum mahasiswa mengisi data diri.
  Future<void> requestStudentSignupOtp(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Pendaftaran hanya diizinkan menggunakan email kampus @$studentEmailDomain.',
      );
    }
    try {
      await _client.functions.invoke(
        'auth-signup-otp',
        body: {'email': cleanEmail},
      );
    } on FunctionException catch (e) {
      final details = e.details;
      String? code;
      String? message;
      if (details is Map) {
        code = details['error']?.toString();
        message = details['message']?.toString();
      }
      if (code == 'already_registered' || e.status == 409) {
        throw BackendException(
          message ?? 'Email kampus ini sudah terdaftar. Silakan login atau reset password.',
        );
      }
      if (code == 'rate_limited' || e.status == 429) {
        throw BackendException(
          message ?? 'Terlalu banyak permintaan kirim OTP. Coba lagi beberapa saat lagi.',
        );
      }
      if (message != null && message.isNotEmpty) {
        throw BackendException(message);
      }
      throw const BackendException('Gagal mengirim kode OTP. Silakan coba lagi.');
    }
  }

  /// Memverifikasi kode OTP 6 digit dari email kampus (alur Sign Up OTP-first).
  /// Mengembalikan userId jika profil sudah ada, atau null jika mahasiswa perlu melengkapi data diri.
  Future<String?> verifyStudentSignupEmailOtp({
    required String email,
    required String token,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanToken = token.trim();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Pendaftaran hanya diizinkan menggunakan email kampus @$studentEmailDomain.',
      );
    }
    try {
      final res = await _client.auth.verifyOTP(
        type: OtpType.email,
        email: cleanEmail,
        token: cleanToken,
      );
      final user = res.user;
      if (user == null) {
        throw const BackendException('Verifikasi OTP gagal. Silakan periksa kembali kode OTP kamu.');
      }
      final existingProfile = await _client
          .from('profiles')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();
      return existingProfile != null ? user.id : null;
    } on AuthApiException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('expired') || msg.contains('invalid') || e.statusCode == '403' || e.statusCode == '400') {
        throw const BackendException('Kode OTP salah atau sudah kedaluwarsa. Periksa email kampusmu atau kirim ulang OTP.');
      }
      throw BackendException(e.message);
    }
  }

  /// Menyimpan password dan profil lengkap mahasiswa setelah email terverifikasi OTP.
  Future<String> completeStudentSignupProfile({
    required String name,
    required String nim,
    required String prodi,
    required String phone,
    required String password,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw const BackendException('Sesi verifikasi email berakhir. Silakan ulangi verifikasi OTP.');
    }
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
    } on AuthApiException catch (e) {
      final msg = e.message.toLowerCase();
      // Izinkan retry aman jika mahasiswa memperbaiki NIM duplikat dengan password yang sama.
      if (e.code != 'same_password' && !msg.contains('different from the old password')) {
        throw BackendException(e.message);
      }
    }
    try {
      await _client.rpc(
        'complete_student_profile',
        params: {
          'p_name': name.trim(),
          'p_nim': nim.trim(),
          'p_prodi': prodi.trim(),
          'p_phone': phone.trim(),
        },
      );
      return uid;
    } on PostgrestException catch (e) {
      throw BackendException(e.message);
    }
  }

  /// Mengirim ulang kode OTP verifikasi ke email kampus.
  Future<void> resendSignupOtp(String email) => requestStudentSignupOtp(email);

  /// Mengirim tautan reset password ke email kampus yang terdaftar.
  Future<void> sendPasswordResetEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Reset password hanya tersedia untuk email mahasiswa @$studentEmailDomain.',
      );
    }
    final redirectTo = kIsWeb ? Uri.base.origin : resetPasswordMobileRedirectUrl;
    try {
      await _client.auth.resetPasswordForEmail(
        cleanEmail,
        redirectTo: redirectTo,
      );
    } on AuthApiException catch (e) {
      if (e.statusCode == '429' || e.message.toLowerCase().contains('rate limit')) {
        throw const BackendException('Terlalu banyak permintaan reset password. Coba lagi beberapa menit lagi.');
      }
      throw BackendException(e.message);
    }
  }

  /// Memverifikasi kode OTP pemulihan password langsung di dalam aplikasi
  /// (alternatif aman tanpa bergantung pada custom URL scheme deep link).
  Future<void> verifyPasswordRecoveryOtp({
    required String email,
    required String token,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Reset password hanya tersedia untuk email mahasiswa @$studentEmailDomain.',
      );
    }
    try {
      await _client.auth.verifyOTP(
        type: OtpType.recovery,
        email: cleanEmail,
        token: token.trim(),
      );
    } on AuthApiException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('expired') || msg.contains('invalid') || e.statusCode == '403' || e.statusCode == '400') {
        throw const BackendException('Kode OTP reset salah atau sudah kedaluwarsa. Minta kode baru lewat email kampusmu.');
      }
      throw BackendException(e.message);
    }
  }

  /// Memantau event pemulihan password saat pengguna membuka link reset dari email.
  StreamSubscription<AuthState>? listenPasswordRecovery(VoidCallback onRecovery) {
    return _client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        onRecovery();
      }
    });
  }

  /// Menyimpan password baru setelah pengguna masuk melalui tautan reset password di email.
  Future<void> completePasswordRecovery(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthApiException catch (e) {
      final msg = e.message.toLowerCase();
      if (e.code == 'same_password' || msg.contains('different from the old password')) {
        throw const BackendException('Password baru harus berbeda dari password saat ini.');
      }
      throw BackendException(e.message);
    }
    await _client.auth.signOut().catchError((_) {});
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> changeOwnPassword(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthApiException catch (e) {
      final msg = e.message.toLowerCase();
      if (e.code == 'same_password' || msg.contains('different from the old password')) {
        throw const BackendException('Password baru harus berbeda dari password saat ini.');
      }
      throw BackendException(e.message);
    }
  }

  /// Pembaruan data diri mahasiswa sendiri (hanya nomor telepon & prodi; dikunci trigger DB).
  Future<void> updateOwnStudentProfile({
    required String id,
    required String phone,
    required String prodi,
  }) async {
    try {
      await _client
          .from('profiles')
          .update({'phone': phone.trim(), 'prodi': prodi.trim()})
          .eq('id', id);
    } on PostgrestException catch (e) {
      throw BackendException(e.message);
    }
  }

  /// Penghapusan akun mandiri oleh mahasiswa via Edge Function delete-account.
  Future<void> deleteOwnStudentAccount(String password) async {
    try {
      await _client.functions.invoke(
        'delete-account',
        body: {'password': password},
      );
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) {
        throw BackendException(details['error'] as String);
      }
      throw const BackendException('Gagal menghapus akun. Silakan coba lagi.');
    }
  }

  // Akun (lewat Edge Function admin-users karena butuh service role key)

  Future<Map<String, dynamic>> _adminUsers(Map<String, Object?> body) async {
    try {
      final res = await _client.functions.invoke('admin-users', body: body);
      return Map<String, dynamic>.from(res.data as Map);
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) {
        throw BackendException(details['error'] as String);
      }
      throw const BackendException('Server akun tidak merespons. Coba lagi sebentar lagi.');
    }
  }

  Future<String> createAccount({
    required String username,
    required String password,
    required UserRole role,
    required String name,
    String? prodi,
  }) async {
    final data = await _adminUsers({
      'action': 'create',
      'username': username,
      'password': password,
      'role': role.name,
      'name': name,
      'prodi': prodi,
    });
    return data['id'] as String;
  }

  Future<void> setAccountPassword(String id, String password) =>
      _adminUsers({'action': 'set_password', 'id': id, 'password': password});

  Future<void> deleteAccount(String id) => _adminUsers({'action': 'delete', 'id': id});

  Future<void> updateProfile(AppUser user) => _client
      .from('profiles')
      .update({'name': user.name, 'prodi': user.prodi}).eq('id', user.id);

  // Memuat seluruh data yang boleh dilihat akun ini (dibatasi RLS)

  Future<FacilityDatabaseSnapshot> loadAll() async {
    final results = await Future.wait<List<Map<String, dynamic>>>([
      _client.from('profiles').select(),
      _client.from('buildings').select().order('sort_order', ascending: true),
      _client.from('categories').select().order('sort_order', ascending: true),
      _client
          .from('reports')
          .select('*, report_timeline(*)')
          .order('created_at', ascending: false)
          .order('created_at', ascending: true, referencedTable: 'report_timeline')
          .order('id', ascending: true, referencedTable: 'report_timeline'),
      _client
          .from('notifications')
          .select()
          .order('created_at', ascending: false)
          .limit(300),
    ]);

    return FacilityDatabaseSnapshot(
      users: results[0].map(_userFromRow).toList(),
      buildings: results[1].map((r) => r['name'] as String).toList(),
      categories: results[2]
          .map(
            (r) => FacilityCategory(
              id: r['id'] as String,
              name: r['name'] as String,
              icon: iconFromKey(r['icon'] as String),
            ),
          )
          .toList(),
      reports: results[3].map(reportFromRow).toList(),
      notifications: results[4].map(_notificationFromRow).toList(),
    );
  }

  // Master gedung dan kategori

  Future<void> insertBuilding(String name, int sortOrder) =>
      _client.from('buildings').upsert({'name': name, 'sort_order': sortOrder});

  Future<void> renameBuilding(String oldName, String newName) async {
    await _client.from('buildings').update({'name': newName}).eq('name', oldName);
    await _client.from('reports').update({'building': newName}).eq('building', oldName);
  }

  Future<void> deleteBuilding(String name) =>
      _client.from('buildings').delete().eq('name', name);

  Future<void> insertCategory(FacilityCategory category, int sortOrder) =>
      _client.from('categories').upsert({
        'id': category.id,
        'name': category.name,
        'icon': keyFromIcon(category.icon),
        'sort_order': sortOrder,
      });

  Future<void> updateCategory(FacilityCategory category) async {
    await _client.from('categories').update({
      'name': category.name,
      'icon': keyFromIcon(category.icon),
    }).eq('id', category.id);
    await _client
        .from('reports')
        .update({'category_name': category.name}).eq('category_id', category.id);
  }

  Future<void> deleteCategory(String id) => _client.from('categories').delete().eq('id', id);

  // Laporan, linimasa, dan notifikasi

  /// Menghapus segmen metadata EXIF/GPS/XMP (APP1), IPTC (APP13), dan komentar (COM)
  /// dari file JPEG sebelum diunggah agar lokasi GPS dan info perangkat tidak bocor.
  static Uint8List stripJpegExifMetadata(Uint8List bytes) {
    if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) {
      return bytes;
    }
    final out = BytesBuilder(copy: false);
    out.addByte(0xFF);
    out.addByte(0xD8);
    var i = 2;
    while (i + 1 < bytes.length) {
      if (bytes[i] != 0xFF) return bytes;
      while (i < bytes.length && bytes[i] == 0xFF) {
        i++;
      }
      if (i >= bytes.length) break;
      final marker = bytes[i++];
      if (marker == 0xDA || marker == 0xD9) {
        out.addByte(0xFF);
        out.addByte(marker);
        if (i < bytes.length) out.add(bytes.sublist(i));
        return out.toBytes();
      }
      if ((marker >= 0xD0 && marker <= 0xD7) || marker == 0x01) {
        out.addByte(0xFF);
        out.addByte(marker);
        continue;
      }
      if (i + 1 >= bytes.length) return bytes;
      final segLen = (bytes[i] << 8) | bytes[i + 1];
      if (segLen < 2 || i + segLen > bytes.length) return bytes;

      final isMetadata = marker == 0xE1 || marker == 0xED || marker == 0xFE;
      if (!isMetadata) {
        out.addByte(0xFF);
        out.addByte(marker);
        out.add(bytes.sublist(i, i + segLen));
      }
      i += segLen;
    }
    return out.toBytes();
  }

  /// Membuat nama file foto acak 128-bit menggunakan CSPRNG agar URL Storage tidak mudah ditebak.
  static String generateRandomPhotoFilename(String ext, {Random? random}) {
    final rng = random ?? Random.secure();
    final buf = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buf.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return '$buf.$ext';
  }

  /// Upload foto dari path lokal (atau blob URL di web) dan kembalikan URL publiknya.
  Future<String> uploadPhoto(String localPath) async {
    final rawBytes = await XFile(localPath).readAsBytes();
    final dot = localPath.lastIndexOf('.');
    final rawExt = dot == -1 ? '' : localPath.substring(dot + 1).toLowerCase();
    final ext = const {'png', 'webp', 'heic'}.contains(rawExt) ? rawExt : 'jpg';
    final bytes = ext == 'jpg' ? stripJpegExifMetadata(rawBytes) : rawBytes;
    final contentType = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw const BackendException('Sesi login berakhir. Silakan login kembali sebelum mengunggah foto.');
    }
    final objectPath = '$uid/${generateRandomPhotoFilename(ext)}';

    final bucket = _client.storage.from(_photoBucket);
    await bucket.uploadBinary(objectPath, bytes, fileOptions: FileOptions(contentType: contentType));
    return bucket.getPublicUrl(objectPath);
  }

  /// Menyimpan laporan baru. Kode laporan (LP-tahun-urut) dibuat server.
  Future<FacilityReport> insertReport(FacilityReport draft) async {
    final row = await _client
        .from('reports')
        .insert({
          'id': draft.id,
          'reporter_name': draft.reporterName,
          'reporter_nim': draft.reporterNim,
          'category_id': draft.categoryId,
          'category_name': draft.categoryName,
          'building': draft.building,
          'room': draft.room,
          'title': draft.title,
          'description': draft.description,
          'photos': draft.photos,
          'created_at': draft.createdAt.toUtc().toIso8601String(),
          'updated_at': draft.updatedAt.toUtc().toIso8601String(),
        })
        .select()
        .single();
    return reportFromRow(row);
  }

  /// Menyimpan kolom alur kerja laporan. Petugas hanya mengirim teknisi dan foto bukti,
  /// pelapor hanya mengirim rating, supaya data basi di satu HP tidak menimpa isian HP lain.
  Future<void> updateReport(FacilityReport r, {required bool asStaff}) =>
      _client.from('reports').update({
        'status': r.status.name,
        'is_student_confirmed': r.isStudentConfirmed,
        'updated_at': r.updatedAt.toUtc().toIso8601String(),
        'resolved_at': r.resolvedAt?.toUtc().toIso8601String(),
        if (asStaff) ...{
          'assigned_technician': r.assignedTechnician,
          'proof_photos': r.proofPhotos,
        } else ...{
          'rating': r.rating,
          'rating_comment': r.ratingComment,
        },
      }).eq('id', r.id);

  /// Menyimpan entri linimasa ke server. Notifikasi dibuat otomatis oleh trigger
  /// database (reports_notify_insert, report_timeline_notify_insert, support_report)
  /// sehingga parameter [notifications] hanya dipakai oleh backend tiruan di test.
  Future<void> appendReportEvents({
    required String reportId,
    List<ReportTimelineEntry> timeline = const [],
    List<InAppNotification> notifications = const [],
  }) async {
    if (timeline.isNotEmpty) {
      await _client.from('report_timeline').insert([
        for (final e in timeline)
          {
            'report_id': reportId,
            'status': e.status.name,
            'actor': e.actor,
            'role': e.role,
            'note': e.note,
            'created_at': e.timestamp.toUtc().toIso8601String(),
            'proof_photo_url': e.proofPhotoUrl,
          },
      ]);
    }
  }

  /// "Saya juga mengalami". False jika sudah pernah mendukung atau pelapornya sendiri.
  Future<bool> supportReport(String reportId) async {
    final result = await _client.rpc('support_report', params: {'p_report_id': reportId});
    return result == true;
  }

  Future<void> markAllNotificationsRead(String scope) => _client
      .from('notifications')
      .update({'is_read': true}).inFilter('recipient_scope', [scope, 'all']);

  Future<void> markNotificationRead(String id) =>
      _client.from('notifications').update({'is_read': true}).eq('id', id);

  // Realtime: setiap perubahan tabel memicu onChange (repository memuat ulang data)

  void subscribe(VoidCallback onChange) {
    _channel ??= _client
        .channel('technocare-db')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  Future<void> unsubscribe() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) await _client.removeChannel(channel);
  }

  // Konversi baris tabel ke model

  static AppUser _userFromRow(Map<String, dynamic> r) => AppUser(
        id: r['id'] as String,
        username: r['username'] as String,
        role: _enumByName(UserRole.values, r['role'] as String, UserRole.mahasiswa),
        name: r['name'] as String,
        nim: r['nim'] as String?,
        prodi: r['prodi'] as String?,
        email: r['email'] as String?,
        phone: r['phone'] as String?,
      );

  static DateTime _time(Object? value) => DateTime.parse(value as String).toLocal();

  static FacilityReport reportFromRow(Map<String, dynamic> r) {
    final timelineRows = (r['report_timeline'] as List?) ?? const [];
    return FacilityReport(
      id: r['id'] as String,
      code: r['code'] as String,
      reporterName: r['reporter_name'] as String,
      reporterNim: r['reporter_nim'] as String,
      categoryId: r['category_id'] as String,
      categoryName: r['category_name'] as String,
      building: r['building'] as String,
      room: r['room'] as String,
      title: r['title'] as String,
      description: r['description'] as String,
      status: _enumByName(ReportStatus.values, r['status'] as String, ReportStatus.dilaporkan),
      isStudentConfirmed: r['is_student_confirmed'] as bool,
      assignedTechnician: r['assigned_technician'] as String?,
      photos: List<String>.from(r['photos'] as List),
      proofPhotos: List<String>.from(r['proof_photos'] as List),
      createdAt: _time(r['created_at']),
      updatedAt: _time(r['updated_at']),
      resolvedAt: r['resolved_at'] == null ? null : _time(r['resolved_at']),
      timeline: [
        for (final t in timelineRows.cast<Map<String, dynamic>>())
          ReportTimelineEntry(
            status: _enumByName(ReportStatus.values, t['status'] as String, ReportStatus.dilaporkan),
            actor: t['actor'] as String,
            role: t['role'] as String,
            note: t['note'] as String,
            timestamp: _time(t['created_at']),
            proofPhotoUrl: t['proof_photo_url'] as String?,
          ),
      ],
      rating: r['rating'] as int?,
      ratingComment: r['rating_comment'] as String?,
      meTooCount: r['me_too_count'] as int,
      supporterNims: List<String>.from(r['supporter_nims'] as List),
    );
  }

  static InAppNotification _notificationFromRow(Map<String, dynamic> r) => InAppNotification(
        id: r['id'] as String,
        reportCode: r['report_code'] as String,
        title: r['title'] as String,
        message: r['message'] as String,
        timestamp: _time(r['created_at']),
        recipientScope: r['recipient_scope'] as String,
        isRead: r['is_read'] as bool,
        isPopupShown: r['is_popup_shown'] as bool,
      );

  static T _enumByName<T extends Enum>(List<T> values, String name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
