import 'dart:async';
import 'package:flutter/material.dart';
import 'package:techno_care/data/facility_database.dart';
import 'package:techno_care/models/facility_models.dart';
import 'package:techno_care/state/facility_repository.dart';

/// Server Supabase tiruan di memori. Beberapa [FakeFacilityDatabase] (satu per "HP")
/// bisa memakai server yang sama untuk menguji sinkronisasi Realtime.
class FakeServer {
  final Map<String, String> passwords = {
    '112233': '123456',
    '2411001': '2411001',
    '445566': '123456',
  };
  final List<AppUser> users = [
    AppUser(id: 'u_admin', username: '112233', role: UserRole.admin, name: 'Admin Sarpras'),
    AppUser(
      id: 'u_farid',
      username: '2411001',
      role: UserRole.mahasiswa,
      name: 'Farid Noor Rahman',
      nim: '2411001',
      prodi: 'S1 Informatika',
    ),
    AppUser(
      id: 'u_teknisi',
      username: '445566',
      role: UserRole.teknisi,
      name: 'Teknisi Sarpras',
      prodi: 'Umum & Multi-Bidang',
    ),
  ];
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
}

class FakeFacilityDatabase implements FacilityDatabase {
  FakeFacilityDatabase([FakeServer? server]) : server = server ?? FakeServer();

  final FakeServer server;
  String? _sessionUserId;
  VoidCallback? _subscription;

  AppUser get _sessionUser => server.users.firstWhere((u) => u.id == _sessionUserId);

  Future<void> _network() async {
    if (server.offline) throw Exception('SocketException: koneksi terputus');
  }

  @override
  bool get hasSession => _sessionUserId != null;

  @override
  Future<String?> signIn(String username, String password) async {
    await _network();
    final key = username.toLowerCase();
    if (server.passwords[key] != password) return null;
    final user = server.users.where((u) => u.username.toLowerCase() == key).firstOrNull;
    _sessionUserId = user?.id;
    return user?.id;
  }

  @override
  Future<void> signOut() async => _sessionUserId = null;

  @override
  Future<void> changeOwnPassword(String newPassword) async {
    await _network();
    server.passwords[_sessionUser.username.toLowerCase()] = newPassword;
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
    if (server.passwords.containsKey(username.toLowerCase())) {
      throw const BackendException('NIM/ID sudah terdaftar.');
    }
    server._accountSeq += 1;
    final id = 'u_new_${server._accountSeq}';
    server.passwords[username.toLowerCase()] = password;
    server.users.add(AppUser(
      id: id,
      username: username,
      role: role,
      name: name,
      nim: role == UserRole.mahasiswa ? username : null,
      prodi: prodi,
    ));
    server._changed();
    return id;
  }

  @override
  Future<void> setAccountPassword(String id, String password) async {
    await _network();
    final user = server.users.firstWhere((u) => u.id == id);
    server.passwords[user.username.toLowerCase()] = password;
  }

  @override
  Future<void> deleteAccount(String id) async {
    await _network();
    final user = server.users.firstWhere((u) => u.id == id);
    server.passwords.remove(user.username.toLowerCase());
    server.users.removeWhere((u) => u.id == id);
    server._changed();
  }

  @override
  Future<void> updateProfile(AppUser user) async {
    await _network();
    final stored = server.users.firstWhere((u) => u.id == user.id);
    stored
      ..name = user.name
      ..prodi = user.prodi;
    server._changed();
  }

  @override
  Future<void> syncReporterName(String nim, String newName) async {
    await _network();
    for (final r in server.reports.where((r) => r.reporterNim == nim)) {
      r.reporterName = newName;
    }
    server._changed();
  }

  @override
  Future<FacilityDatabaseSnapshot> loadAll() async {
    await _network();
    return FacilityDatabaseSnapshot(
      users: server.users.map(_copyUser).toList(),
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
