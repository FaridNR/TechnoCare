import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;
import 'package:techno_care/data/facility_database.dart';
import 'package:techno_care/models/facility_models.dart';
import 'package:techno_care/state/facility_repository.dart';

/// Server Supabase tiruan di memori. Beberapa [FakeFacilityDatabase] (satu per "HP")
/// bisa memakai server yang sama untuk menguji sinkronisasi Realtime.
class FakeServer {
  final Map<String, String> passwords = {
    'admin': '123456',
    '2411001': '2411001',
    'teknisi1': '123456',
  };
  final List<AppUser> users = [
    AppUser(id: 'u_admin', username: 'admin', role: UserRole.admin, name: 'Admin Sarpras'),
    AppUser(
      id: 'u_farid',
      username: '2411001',
      role: UserRole.mahasiswa,
      name: 'Farid Noor Rahman',
      nim: '2411001',
      prodi: 'S1 Informatika',
      email: 'farid@students.universitasmulia.ac.id',
      phone: '081234567890',
    ),
    AppUser(
      id: 'u_teknisi',
      username: 'teknisi1',
      role: UserRole.teknisi,
      name: 'Teknisi Sarpras',
      prodi: 'Umum & Multi-Bidang',
    ),
  ];

  /// Akun mahasiswa baru yang menunggu verifikasi OTP email (`email -> otp`).
  final Map<String, String> pendingOtpByEmail = {};
  final List<String> sentResetEmails = [];
  int resendOtpCount = 0;

  final List<String> buildings = [
    'Gedung Putih',
    'Gedung Chengho',
    'Gedung FEB',
    'Gedung Teknik',
    'Domain Radio',
  ];
  final List<FacilityCategory> categories = const [
    FacilityCategory(id: 'cat_ac', name: 'AC & Pendingin Ruangan', icon: Icons.ac_unit),
    FacilityCategory(id: 'cat_net', name: 'Jaringan Wi-Fi & Internet', icon: Icons.wifi),
    FacilityCategory(id: 'cat_elec', name: 'Kelistrikan & Lampu', icon: Icons.lightbulb_outline),
    FacilityCategory(id: 'cat_proj', name: 'Proyektor & Sound System', icon: Icons.videocam_outlined),
    FacilityCategory(id: 'cat_furn', name: 'Furnitur, Kursi & Meja', icon: Icons.chair_outlined),
    FacilityCategory(id: 'cat_sani', name: 'Sanitasi & Toilet', icon: Icons.water_drop_outlined),
    FacilityCategory(id: 'cat_bldg', name: 'Pintu, Jendela & Plafon', icon: Icons.door_front_door_outlined),
    FacilityCategory(id: 'cat_clean', name: 'Kebersihan & Fasilitas Umum', icon: Icons.cleaning_services_outlined),
  ].toList();
  final List<FacilityReport> reports = [];
  final List<InAppNotification> notifications = [];
  final List<String> uploadedPhotos = [];
  final Set<VoidCallback> _subscribers = {};
  final Set<FakeFacilityDatabase> _clients = {};
  int _reportSeq = 0;
  int _accountSeq = 0;

  /// Kalau true, setiap panggilan ke server gagal seperti koneksi terputus.
  bool offline = false;

  /// Kalau true, setiap perubahan dikirim ke HP lain seperti Supabase Realtime.
  /// Default mati supaya test biasa tidak menyisakan timer muat-ulang.
  bool realtime = false;

  void _changed() {
    for (final listener in _subscribers.toList()) {
      scheduleMicrotask(listener);
    }
  }

  /// Mensimulasikan pengguna mengklik tautan reset password di email.
  void triggerPasswordRecovery(String userId) {
    for (final client in _clients.toList()) {
      client._enterRecovery(userId);
    }
  }
}

class FakeFacilityDatabase implements FacilityDatabase {
  FakeFacilityDatabase([FakeServer? server]) : server = server ?? FakeServer() {
    this.server._clients.add(this);
  }

  final FakeServer server;
  String? _sessionUserId;
  String? _recoveryUserId;
  String? _pendingProfileEmail;
  VoidCallback? _subscription;
  VoidCallback? _recoveryListener;

  AppUser get _sessionUser => server.users.firstWhere((u) => u.id == _sessionUserId);

  Future<void> _network() async {
    if (server.offline) throw Exception('SocketException: koneksi terputus');
  }

  void _enterRecovery(String userId) {
    _recoveryUserId = userId;
    _sessionUserId = userId;
    _recoveryListener?.call();
  }

  @override
  bool get hasSession => _sessionUserId != null;

  @override
  Future<String?> signIn(String identifier, String password) async {
    await _network();
    final clean = identifier.trim();
    AppUser? user;

    if (clean.contains('@')) {
      final cleanEmail = clean.toLowerCase();
      if (!isCampusStudentEmail(cleanEmail)) {
        throw const AuthFailureException(
          LoginStatus.invalidDomain,
          'Login dengan email hanya diizinkan menggunakan @$studentEmailDomain.',
        );
      }
      user = server.users
          .where((u) => u.email?.toLowerCase() == cleanEmail)
          .firstOrNull;
    } else {
      final key = clean.toLowerCase();
      user = server.users
          .where(
            (u) =>
                u.username.toLowerCase() == key ||
                (u.nim != null && u.nim!.toLowerCase() == key),
          )
          .firstOrNull;
    }

    if (user == null) return null;

    if (user.email != null && server.pendingOtpByEmail.containsKey(user.email!.toLowerCase())) {
      throw const AuthFailureException(
        LoginStatus.emailNotConfirmed,
        'Akun belum diverifikasi. Masukkan kode OTP dari email kampusmu.',
      );
    }

    if (server.passwords[user.username.toLowerCase()] != password) return null;
    _sessionUserId = user.id;
    return user.id;
  }

  @override
  Future<void> requestStudentSignupOtp(String email) async {
    await _network();
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Pendaftaran hanya diizinkan menggunakan email kampus @$studentEmailDomain.',
      );
    }
    if (server.users.any((u) => u.email?.toLowerCase() == cleanEmail)) {
      throw const BackendException(
        'Email kampus ini sudah terdaftar. Silakan login atau reset password.',
      );
    }
    if (server.pendingOtpByEmail.containsKey(cleanEmail)) {
      server.resendOtpCount += 1;
    }
    server.pendingOtpByEmail[cleanEmail] = '123456';
  }

  @override
  Future<String?> verifyStudentSignupEmailOtp({
    required String email,
    required String token,
  }) async {
    await _network();
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Pendaftaran hanya diizinkan menggunakan email kampus @$studentEmailDomain.',
      );
    }
    final expected = server.pendingOtpByEmail[cleanEmail];
    if (expected == null || expected != token.trim()) {
      throw const BackendException(
        'Kode OTP salah atau sudah kedaluwarsa. Periksa email kampusmu atau kirim ulang OTP.',
      );
    }
    server.pendingOtpByEmail.remove(cleanEmail);
    final existing = server.users.where((u) => u.email?.toLowerCase() == cleanEmail).firstOrNull;
    if (existing != null) {
      _sessionUserId = existing.id;
      _pendingProfileEmail = null;
      return existing.id;
    }
    _pendingProfileEmail = cleanEmail;
    return null;
  }

  @override
  Future<String> completeStudentSignupProfile({
    required String name,
    required String nim,
    required String prodi,
    required String phone,
    required String password,
  }) async {
    await _network();
    final cleanEmail = _pendingProfileEmail;
    if (cleanEmail == null || !isCampusStudentEmail(cleanEmail)) {
      throw const BackendException('Sesi verifikasi email berakhir. Silakan ulangi verifikasi OTP.');
    }
    final cleanNim = nim.trim();
    if (server.users.any((u) => u.email?.toLowerCase() == cleanEmail)) {
      throw const BackendException('Profil mahasiswa sudah terdaftar.');
    }
    if (server.users.any(
      (u) =>
          u.username.toLowerCase() == cleanNim.toLowerCase() ||
          (u.nim != null && u.nim!.toLowerCase() == cleanNim.toLowerCase()),
    )) {
      throw const BackendException('NIM sudah terdaftar di TechnoCare.');
    }
    server._accountSeq += 1;
    final id = 'u_student_${server._accountSeq}';
    server.passwords[cleanNim.toLowerCase()] = password;
    server.users.add(AppUser(
      id: id,
      username: cleanNim,
      role: UserRole.mahasiswa,
      name: name.trim(),
      nim: cleanNim,
      prodi: prodi.trim(),
      email: cleanEmail,
      phone: phone.trim(),
    ));
    _sessionUserId = id;
    _pendingProfileEmail = null;
    server._changed();
    return id;
  }

  @override
  Future<void> resendSignupOtp(String email) async {
    await _network();
    final cleanEmail = email.trim().toLowerCase();
    if (!server.pendingOtpByEmail.containsKey(cleanEmail)) {
      throw const BackendException('Tidak ada verifikasi OTP tertunda untuk email ini.');
    }
    server.resendOtpCount += 1;
    server.pendingOtpByEmail[cleanEmail] = '123456';
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _network();
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Reset password hanya tersedia untuk email mahasiswa @$studentEmailDomain.',
      );
    }
    server.sentResetEmails.add(cleanEmail);
  }

  @override
  Future<void> verifyPasswordRecoveryOtp({
    required String email,
    required String token,
  }) async {
    await _network();
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      throw const BackendException(
        'Reset password hanya tersedia untuk email mahasiswa @$studentEmailDomain.',
      );
    }
    if (token.trim() != '654321') {
      throw const BackendException(
        'Kode OTP reset salah atau sudah kedaluwarsa. Minta kode baru lewat email kampusmu.',
      );
    }
    final user = server.users.where((u) => u.email?.toLowerCase() == cleanEmail).firstOrNull;
    if (user == null) {
      throw const BackendException('Kode OTP reset salah atau sudah kedaluwarsa.');
    }
    _recoveryUserId = user.id;
  }

  @override
  StreamSubscription<AuthState>? listenPasswordRecovery(VoidCallback onRecovery) {
    _recoveryListener = onRecovery;
    return null;
  }

  @override
  Future<void> completePasswordRecovery(String newPassword) async {
    await _network();
    final targetId = _recoveryUserId ?? _sessionUserId;
    if (targetId == null) {
      throw const BackendException('Sesi pemulihan password tidak ditemukan.');
    }
    final user = server.users.firstWhere((u) => u.id == targetId);
    if (server.passwords[user.username.toLowerCase()] == newPassword) {
      throw const BackendException('Password baru harus berbeda dari password saat ini.');
    }
    server.passwords[user.username.toLowerCase()] = newPassword;
    _recoveryUserId = null;
    _sessionUserId = null;
  }

  @override
  Future<void> signOut() async {
    _sessionUserId = null;
    _recoveryUserId = null;
    _pendingProfileEmail = null;
  }

  @override
  Future<void> changeOwnPassword(String newPassword) async {
    await _network();
    final currentPass = server.passwords[_sessionUser.username.toLowerCase()];
    if (currentPass == newPassword) {
      throw const BackendException('Password baru harus berbeda dari password saat ini.');
    }
    server.passwords[_sessionUser.username.toLowerCase()] = newPassword;
  }

  @override
  Future<void> updateOwnStudentProfile({
    required String id,
    required String phone,
    required String prodi,
  }) async {
    await _network();
    final stored = server.users.firstWhere((u) => u.id == id);
    if (!stored.isMahasiswa || _sessionUserId != id) {
      throw const BackendException('Tidak memiliki izin untuk mengubah profil ini.');
    }
    stored
      ..phone = phone.trim()
      ..prodi = prodi.trim();
    server._changed();
  }

  @override
  Future<void> deleteOwnStudentAccount(String password) async {
    await _network();
    final user = _sessionUser;
    if (!user.isMahasiswa) {
      throw const BackendException('Hanya akun mahasiswa yang dapat dihapus secara mandiri.');
    }
    final expected = server.passwords[user.username.toLowerCase()];
    if (expected == null || expected != password.trim()) {
      throw const BackendException('Password saat ini salah.');
    }
    for (var i = 0; i < server.reports.length; i++) {
      final report = server.reports[i];
      final isReporter = user.nim != null && report.reporterNim == user.nim;
      final isSupporter = user.nim != null && report.supporterNims.contains(user.nim);
      if (isReporter || isSupporter) {
        final nextSupporters = List<String>.from(report.supporterNims);
        if (user.nim != null) nextSupporters.remove(user.nim);
        final nextTimeline = isReporter
            ? report.timeline
                .map(
                  (e) => e.role == 'Mahasiswa Pelapor'
                      ? ReportTimelineEntry(
                          status: e.status,
                          actor: 'Pelapor (Akun Dihapus)',
                          role: e.role,
                          note: e.note,
                          timestamp: e.timestamp,
                          proofPhotoUrl: e.proofPhotoUrl,
                        )
                      : e,
                )
                .toList()
            : List<ReportTimelineEntry>.from(report.timeline);
        server.reports[i] = FacilityReport(
          id: report.id,
          code: report.code,
          reporterName: isReporter ? 'Pelapor (Akun Dihapus)' : report.reporterName,
          reporterNim: isReporter ? 'deleted' : report.reporterNim,
          categoryId: report.categoryId,
          categoryName: report.categoryName,
          building: report.building,
          room: report.room,
          title: report.title,
          description: report.description,
          status: report.status,
          assignedTechnician: report.assignedTechnician,
          photos: List<String>.from(report.photos),
          proofPhotos: List<String>.from(report.proofPhotos),
          createdAt: report.createdAt,
          updatedAt: report.updatedAt,
          resolvedAt: report.resolvedAt,
          rating: report.rating,
          ratingComment: report.ratingComment,
          meTooCount: isSupporter ? (report.meTooCount - 1).clamp(1, 999999) : report.meTooCount,
          supporterNims: nextSupporters,
          isStudentConfirmed: report.isStudentConfirmed,
          timeline: nextTimeline,
        );
      }
    }
    if (user.nim != null) {
      server.notifications.removeWhere((n) => n.recipientScope == 'nim:${user.nim}');
    }
    server.passwords.remove(user.username.toLowerCase());
    server.users.removeWhere((u) => u.id == user.id);
    _sessionUserId = null;
    server._changed();
  }

  @override
  Future<String> createAccount({
    required String username,
    required String password,
    required UserRole role,
    required String name,
    String? prodi,
  }) async {
    await _network();
    if (role != UserRole.teknisi) {
      throw const BackendException('Admin hanya dapat menambahkan akun teknisi.');
    }
    if (server.passwords.containsKey(username.toLowerCase())) {
      throw const BackendException('ID Teknisi sudah terdaftar.');
    }
    server._accountSeq += 1;
    final id = 'u_new_${server._accountSeq}';
    server.passwords[username.toLowerCase()] = password;
    server.users.add(AppUser(
      id: id,
      username: username,
      role: role,
      name: name,
      nim: null,
      prodi: prodi,
    ));
    server._changed();
    return id;
  }

  @override
  Future<void> setAccountPassword(String id, String password) async {
    await _network();
    final user = server.users.firstWhere((u) => u.id == id);
    if (!user.isTeknisi) {
      throw const BackendException('Admin hanya dapat mengganti password akun teknisi.');
    }
    server.passwords[user.username.toLowerCase()] = password;
  }

  @override
  Future<void> deleteAccount(String id) async {
    await _network();
    final user = server.users.firstWhere((u) => u.id == id);
    if (!user.isTeknisi) {
      throw const BackendException('Admin hanya dapat menghapus akun teknisi.');
    }
    server.passwords.remove(user.username.toLowerCase());
    server.users.removeWhere((u) => u.id == id);
    server._changed();
  }

  @override
  Future<void> updateProfile(AppUser user) async {
    await _network();
    final stored = server.users.firstWhere((u) => u.id == user.id);
    if (!stored.isTeknisi) {
      throw const BackendException('Admin hanya dapat mengubah profil teknisi.');
    }
    stored
      ..name = user.name
      ..prodi = user.prodi;
    server._changed();
  }

  @override
  Future<FacilityDatabaseSnapshot> loadAll() async {
    await _network();
    final sessionUser = server.users.where((u) => u.id == _sessionUserId).firstOrNull;
    if (sessionUser == null) {
      return const FacilityDatabaseSnapshot(
        users: [],
        buildings: [],
        categories: [],
        reports: [],
        notifications: [],
      );
    }
    final visibleUsers = sessionUser.isMahasiswa
        ? [_copyUser(sessionUser)]
        : server.users.map(_copyUser).toList();
    return FacilityDatabaseSnapshot(
      users: visibleUsers,
      buildings: List.of(server.buildings),
      categories: List.of(server.categories),
      reports: server.reports.map(_copyReport).toList(),
      notifications: server.notifications.map(_copyNotification).toList(),
    );
  }

  @override
  Future<void> insertBuilding(String name, int sortOrder) async {
    await _network();
    server.buildings.add(name);
    server._changed();
  }

  @override
  Future<void> renameBuilding(String oldName, String newName) async {
    await _network();
    final idx = server.buildings.indexOf(oldName);
    if (idx != -1) server.buildings[idx] = newName;
    for (final r in server.reports.where((r) => r.building == oldName)) {
      r.building = newName;
    }
    server._changed();
  }

  @override
  Future<void> deleteBuilding(String name) async {
    await _network();
    server.buildings.remove(name);
    server._changed();
  }

  @override
  Future<void> insertCategory(FacilityCategory category, int sortOrder) async {
    await _network();
    server.categories.add(category);
    server._changed();
  }

  @override
  Future<void> updateCategory(FacilityCategory category) async {
    await _network();
    final idx = server.categories.indexWhere((c) => c.id == category.id);
    if (idx != -1) server.categories[idx] = category;
    for (final r in server.reports.where((r) => r.categoryId == category.id)) {
      r.categoryName = category.name;
    }
    server._changed();
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _network();
    server.categories.removeWhere((c) => c.id == id);
    server._changed();
  }

  @override
  Future<String> uploadPhoto(String localPath) async {
    await _network();
    final url = 'https://storage.test/report-photos/${localPath.split('/').last}';
    server.uploadedPhotos.add(url);
    return url;
  }

  @override
  Future<FacilityReport> insertReport(FacilityReport draft) async {
    await _network();
    server._reportSeq += 1;
    final code = 'LP-${DateTime.now().year}-${server._reportSeq.toString().padLeft(4, '0')}';
    final stored = _copyReport(draft, code: code);
    server.reports.insert(0, stored);
    server._changed();
    return _copyReport(stored);
  }

  @override
  Future<void> updateReport(FacilityReport r, {required bool asStaff}) async {
    await _network();
    final stored = server.reports.firstWhere((s) => s.id == r.id);
    stored
      ..status = r.status
      ..isStudentConfirmed = r.isStudentConfirmed
      ..updatedAt = r.updatedAt
      ..resolvedAt = r.resolvedAt;
    if (asStaff) {
      if (_sessionUser.isTeknisi &&
          stored.assignedTechnician != null &&
          stored.assignedTechnician!.trim().isNotEmpty &&
          r.assignedTechnician != stored.assignedTechnician) {
        throw const BackendException(
          'Nama teknisi yang mengerjakan sudah terkunci dan tidak dapat diubah',
        );
      }
      stored.assignedTechnician = r.assignedTechnician;
      stored.proofPhotos
        ..clear()
        ..addAll(r.proofPhotos);
    } else {
      stored
        ..rating = r.rating
        ..ratingComment = r.ratingComment;
    }
    server._changed();
  }

  @override
  Future<void> appendReportEvents({
    required String reportId,
    List<ReportTimelineEntry> timeline = const [],
    List<InAppNotification> notifications = const [],
  }) async {
    await _network();
    server.reports.firstWhere((s) => s.id == reportId).timeline.addAll(timeline);
    server.notifications.insertAll(0, notifications.map(_copyNotification));
    server._changed();
  }

  @override
  Future<bool> supportReport(String reportId) async {
    await _network();
    final key = _sessionUser.nim ?? _sessionUser.id;
    final stored = server.reports.firstWhere((s) => s.id == reportId);
    if (stored.reporterNim == key || stored.supporterNims.contains(key)) return false;
    stored.supporterNims.add(key);
    stored.meTooCount += 1;
    server._changed();
    return true;
  }

  @override
  Future<void> markAllNotificationsRead(String scope) async {
    await _network();
    for (final n in server.notifications) {
      if (n.recipientScope == scope || n.recipientScope == 'all') n.isRead = true;
    }
  }

  @override
  Future<void> markNotificationRead(String id) async {
    await _network();
    for (final n in server.notifications.where((n) => n.id == id)) {
      n.isRead = true;
    }
  }

  @override
  void subscribe(VoidCallback onChange) {
    if (!server.realtime) return;
    _subscription = onChange;
    server._subscribers.add(onChange);
  }

  @override
  Future<void> unsubscribe() async {
    final sub = _subscription;
    if (sub != null) server._subscribers.remove(sub);
    _subscription = null;
  }

  static AppUser _copyUser(AppUser u) => AppUser(
        id: u.id,
        username: u.username,
        role: u.role,
        name: u.name,
        nim: u.nim,
        prodi: u.prodi,
        email: u.email,
        phone: u.phone,
      );

  static FacilityReport _copyReport(FacilityReport r, {String? code}) => FacilityReport(
        id: r.id,
        code: code ?? r.code,
        reporterName: r.reporterName,
        reporterNim: r.reporterNim,
        categoryId: r.categoryId,
        categoryName: r.categoryName,
        building: r.building,
        room: r.room,
        title: r.title,
        description: r.description,
        status: r.status,
        isStudentConfirmed: r.isStudentConfirmed,
        assignedTechnician: r.assignedTechnician,
        photos: r.photos,
        proofPhotos: r.proofPhotos,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        resolvedAt: r.resolvedAt,
        timeline: List.of(r.timeline),
        rating: r.rating,
        ratingComment: r.ratingComment,
        meTooCount: r.meTooCount,
        supporterNims: r.supporterNims,
      );

  static InAppNotification _copyNotification(InAppNotification n) => InAppNotification(
        id: n.id,
        reportCode: n.reportCode,
        title: n.title,
        message: n.message,
        timestamp: n.timestamp,
        recipientScope: n.recipientScope,
        isRead: n.isRead,
        isPopupShown: n.isPopupShown,
      );
}

/// Repository yang terhubung ke server tiruan. Pakai [server] yang sama untuk beberapa HP.
FacilityRepository fakeRepository([FakeServer? server]) =>
    FacilityRepository(database: FakeFacilityDatabase(server));
