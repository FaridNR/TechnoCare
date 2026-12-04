import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/facility_models.dart';

/// NIM/ID login dipetakan ke email internal di Supabase Auth: `<nim>@technocare.local`.
/// Harus sama dengan AUTH_EMAIL_DOMAIN di supabase/functions/admin-users dan seed.sql.
const String authEmailDomain = 'technocare.local';

/// Batas minimal password bawaan Supabase Auth.
const int minPasswordLength = 6;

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

  /// Mengembalikan id akun jika NIM/ID dan password cocok, null jika salah.
  /// Error jaringan dilempar supaya bisa dibedakan dari password salah.
  Future<String?> signIn(String username, String password) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: '${username.toLowerCase()}@$authEmailDomain',
        password: password,
      );
      return res.user?.id;
    } on AuthApiException catch (e) {
      if (e.statusCode == '400') return null;
      rethrow;
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> changeOwnPassword(String newPassword) =>
      _client.auth.updateUser(UserAttributes(password: newPassword));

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

  Future<void> syncReporterName(String nim, String newName) => _client
      .from('reports')
      .update({'reporter_name': newName}).eq('reporter_nim', nim);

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

  /// Upload foto dari path lokal (atau blob URL di web) dan kembalikan URL publiknya.
  Future<String> uploadPhoto(String localPath) async {
    final bytes = await XFile(localPath).readAsBytes();
    final dot = localPath.lastIndexOf('.');
    final rawExt = dot == -1 ? '' : localPath.substring(dot + 1).toLowerCase();
    final ext = const {'png', 'webp', 'heic'}.contains(rawExt) ? rawExt : 'jpg';
    final contentType = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';
    final objectPath = '${_client.auth.currentUser!.id}/${DateTime.now().microsecondsSinceEpoch}.$ext';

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
    if (notifications.isNotEmpty) {
      await _client.from('notifications').insert([
        for (final n in notifications)
          {
            'id': n.id,
            'report_code': n.reportCode,
            'title': n.title,
            'message': n.message,
            'created_at': n.timestamp.toUtc().toIso8601String(),
            'recipient_scope': n.recipientScope,
            'is_read': n.isRead,
            'is_popup_shown': n.isPopupShown,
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
