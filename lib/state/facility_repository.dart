import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/facility_database.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';

class FacilityRepository extends ChangeNotifier {
  static const MethodChannel _osNotifChannel = MethodChannel('techno_care/notifications');
  static const int _maxLoginFailures = 5;
  static const Duration _lockoutDuration = Duration(seconds: 30);

  final FacilityDatabase _db;
  final List<AppUser> _users = [];
  final List<FacilityReport> _reports = [];
  final List<InAppNotification> _notifications = [];
  final List<String> _buildings = [];
  final List<FacilityCategory> _categories = [];

  Future<void> _dbQueue = Future<void>.value();
  Future<void>? _initFuture;
  bool _dbInitialized = false;
  bool _isDbLoading = false;
  String? _lastDbError;
  int _idSequence = 0;

  int _failedLoginAttempts = 0;
  DateTime? _lockedUntil;

  AppUser? _currentUser;
  bool _isRememberLogin = false;
  String? _savedUsername;

  FacilityRepository({FacilityDatabase? database})
      : _db = database ?? FacilityDatabase() {
    _users.addAll(FacilityMockData.initialUsers());
    _reports.addAll(FacilityMockData.initialReports());
    _notifications.addAll(FacilityMockData.initialNotifications());
    _buildings.addAll(FacilityMockData.buildings);
    _categories.addAll(FacilityMockData.categories);
    // Aplikasi selalu mulai dari halaman Login terlebih dahulu
    _currentUser = null;
  }

  String _nextId(String prefix) {
    _idSequence += 1;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idSequence';
  }

  void _enqueueDbWrite(Future<void> Function() task) {
    _dbQueue = _dbQueue.then((_) async {
      try {
        await task();
      } catch (e) {
        debugPrint('SQLite write error: $e');
        if (_dbInitialized) {
          _lastDbError = 'Gagal menyimpan perubahan ke database lokal.';
          notifyListeners();
        }
      }
    });
  }

  bool get isDbLoading => _isDbLoading;
  String? get lastDbError => _lastDbError;
  void clearDbError() {
    if (_lastDbError != null) {
      _lastDbError = null;
      notifyListeners();
    }
  }

  /// Menunggu seluruh antrean penulisan SQLite selesai.
  Future<void> flushDatabase() => _dbQueue;

  /// Menutup koneksi database SQLite.
  Future<void> closeDatabase() async {
    await _dbQueue;
    await _db.close();
  }

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get _isAdmin => _currentUser?.isAdmin == true;
  bool get _isTeknisi => _currentUser?.isTeknisi == true;
  UserRole get currentRole => _currentUser?.role ?? UserRole.mahasiswa;

  bool get isRememberLogin => _isRememberLogin;
  String? get savedUsername => _savedUsername;
  int get remainingLockoutSeconds {
    if (_lockedUntil == null) return 0;
    final diff = _lockedUntil!.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff + 1 : 0;
  }

  String get _currentScope {
    final user = _currentUser;
    if (user == null) return '';
    if (user.isAdmin) return 'admin';
    if (user.isTeknisi) return 'teknisi';
    return 'nim:${user.nim ?? user.username}';
  }

  bool _isVisibleToCurrentUser(InAppNotification n) {
    final scope = _currentScope;
    if (scope.isEmpty) return false;
    return n.recipientScope == scope || n.recipientScope == 'all';
  }

  bool isReportOwner(FacilityReport report) {
    final user = _currentUser;
    return user != null &&
        user.isMahasiswa &&
        user.nim != null &&
        report.reporterNim == user.nim;
  }

  List<AppUser> get allUsers => List.unmodifiable(_users);
  List<AppUser> get students => List.unmodifiable(_users.where((u) => u.isMahasiswa).toList());
  List<AppUser> get technicians => List.unmodifiable(_users.where((u) => u.isTeknisi).toList());
  List<FacilityReport> get reports => List.unmodifiable(_reports);
  List<InAppNotification> get notifications =>
      List.unmodifiable(_notifications.where(_isVisibleToCurrentUser).toList());
  List<String> get buildings => List.unmodifiable(_buildings);
  List<FacilityCategory> get categories => List.unmodifiable(_categories);

  /// Semua laporan dari semua mahasiswa yang berstatus Diproses, Diperbaiki, atau Selesai
  List<FacilityReport> get allCampusProcessedReports {
    return _reports.where((r) {
      return r.status == ReportStatus.diproses ||
          r.status == ReportStatus.diperbaiki ||
          r.status == ReportStatus.selesai;
    }).toList();
  }

  int get unreadNotificationCount =>
      _notifications.where((n) => _isVisibleToCurrentUser(n) && !n.isRead).length;

  void _emitRealtimeNotifications(List<InAppNotification> list) {
    for (final notif in list) {
      _dispatchOsNotification(notif);
    }
  }

  void _dispatchOsNotification(InAppNotification notif) {
    // Bridge OS Android & iOS; aman diabaikan pada platform/test tanpa plugin channel.
    _osNotifChannel
        .invokeMethod<void>('showNotification', {
          'id': notif.id.hashCode & 0x7fffffff,
          'title': notif.title,
          'body': notif.message,
          'reportCode': notif.reportCode,
          'recipientScope': notif.recipientScope,
        })
        .catchError((_) {});
  }

  // Inisialisasi SQLite dan preferensi
  Future<void> initDatabase() {
    if (_dbInitialized) return Future<void>.value();
    if (_initFuture != null) return _initFuture!;
    _initFuture = _performInitDatabase();
    return _initFuture!;
  }

  Future<void> _performInitDatabase() async {
    await _dbQueue;
    try {
      final snapshot = await _db.loadAll();
      if (snapshot != null) {
        _users
          ..clear()
          ..addAll(snapshot.users);
        _buildings
          ..clear()
          ..addAll(snapshot.buildings);
        _categories
          ..clear()
          ..addAll(snapshot.categories);
        _reports
          ..clear()
          ..addAll(snapshot.reports);
        _notifications
          ..clear()
          ..addAll(snapshot.notifications);
        _dbInitialized = true;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('SQLite init skipped: $e');
    } finally {
      _initFuture = null;
    }
  }

  Future<void> initPreferences() async {
    _isDbLoading = true;
    notifyListeners();
    try {
      await initDatabase();
      final prefs = await SharedPreferences.getInstance();
      _isRememberLogin = prefs.getBool('cc_remember_login') ?? false;
      _savedUsername = prefs.getString('cc_saved_username');
      // Hapus sisa password plaintext versi lama jika ada
      if (prefs.containsKey('cc_saved_password')) {
        await prefs.remove('cc_saved_password');
      }
    } catch (_) {
    } finally {
      _isDbLoading = false;
      notifyListeners();
    }
  }

  LoginStatus _lastLoginStatus = LoginStatus.success;
  LoginStatus get lastLoginStatus => _lastLoginStatus;

  Future<LoginStatus> loginDetailed(
    String username,
    String password, {
    bool rememberLogin = false,
  }) async {
    if (_lockedUntil != null && DateTime.now().isBefore(_lockedUntil!)) {
      _lastLoginStatus = LoginStatus.lockedOut;
      return LoginStatus.lockedOut;
    }

    if (_initFuture != null) {
      await _initFuture!.timeout(
        const Duration(milliseconds: 400),
        onTimeout: () {},
      );
    }
    final cleanUsername = username.trim().toLowerCase();
    final cleanPassword = password.trim();

    final user = _users.cast<AppUser?>().firstWhere(
      (u) =>
          u?.username.toLowerCase() == cleanUsername ||
          (u?.nim != null && u?.nim!.toLowerCase() == cleanUsername),
      orElse: () => null,
    );

    if (user == null || !PasswordSecurity.verify(cleanPassword, user.password)) {
      _failedLoginAttempts += 1;
      if (_failedLoginAttempts >= _maxLoginFailures) {
        _lockedUntil = DateTime.now().add(_lockoutDuration);
        _failedLoginAttempts = 0;
        _lastLoginStatus = LoginStatus.lockedOut;
        return LoginStatus.lockedOut;
      }
      _lastLoginStatus = LoginStatus.invalidCredentials;
      return LoginStatus.invalidCredentials;
    }

    _failedLoginAttempts = 0;
    _lockedUntil = null;

    if (!PasswordSecurity.isHashed(user.password)) {
      user.password = PasswordSecurity.hash(cleanPassword);
      _enqueueDbWrite(() => _db.updateUserPassword(user.id, user.password));
    }

    _currentUser = user;
    _isRememberLogin = rememberLogin;
    _lastLoginStatus = LoginStatus.success;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cc_saved_password');
      if (rememberLogin) {
        await prefs.setBool('cc_remember_login', true);
        await prefs.setString('cc_saved_username', username.trim());
        _savedUsername = username.trim();
      } else {
        await prefs.remove('cc_remember_login');
        await prefs.remove('cc_saved_username');
        _savedUsername = null;
      }
    } catch (_) {}

    notifyListeners();
    return LoginStatus.success;
  }

  Future<bool> login(
    String username,
    String password, {
    bool rememberLogin = false,
  }) async {
    final status = await loginDetailed(
      username,
      password,
      rememberLogin: rememberLogin,
    );
    return status == LoginStatus.success;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  bool changePassword({
    required String oldPassword,
    required String newPassword,
  }) {
    if (_currentUser == null) return false;
    final cleanOld = oldPassword.trim();
    final cleanNew = newPassword.trim();
    if (cleanNew.length < 4) return false;
    if (!PasswordSecurity.verify(cleanOld, _currentUser!.password)) return false;

    final userId = _currentUser!.id;
    final hashed = PasswordSecurity.hash(cleanNew);
    _currentUser!.password = hashed;
    _enqueueDbWrite(() => _db.updateUserPassword(userId, hashed));
    notifyListeners();
    return true;
  }

  // Manajemen mahasiswa oleh admin
  bool addStudent({
    required String name,
    required String nim,
    required String prodi,
  }) {
    if (!_isAdmin) return false;
    final cleanNim = nim.trim();
    if (cleanNim.isEmpty) return false;
    final exists = _users.any(
      (u) =>
          u.username.toLowerCase() == cleanNim.toLowerCase() ||
          (u.nim != null && u.nim!.toLowerCase() == cleanNim.toLowerCase()),
    );
    if (exists) return false;

    // Password default adalah NIM sesuai instruksi (disimpan dalam bentuk hash)
    final newStudent = AppUser(
      id: _nextId('u'),
      username: cleanNim,
      password: PasswordSecurity.hash(cleanNim),
      role: UserRole.mahasiswa,
      name: name.trim(),
      nim: cleanNim,
      prodi: prodi.trim(),
    );

    _users.add(newStudent);
    _enqueueDbWrite(() => _db.insertUser(newStudent));
    notifyListeners();
    return true;
  }

  bool updateStudent({
    required String id,
    required String name,
    required String prodi,
    String? newPassword,
  }) {
    if (!_isAdmin) return false;
    final student = _users.where((u) => u.id == id).firstOrNull;
    if (student == null) return false;

    final cleanPass = newPassword?.trim();
    if (cleanPass != null && cleanPass.isNotEmpty && cleanPass.length < 4) {
      return false;
    }

    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;
    final oldName = student.name;
    student.name = cleanName;
    student.prodi = prodi.trim();
    if (cleanPass != null && cleanPass.isNotEmpty) {
      student.password = PasswordSecurity.hash(cleanPass);
    }
    _enqueueDbWrite(() => _db.updateUser(student));

    if (student.nim != null && cleanName != oldName) {
      for (final report in _reports) {
        if (report.reporterNim == student.nim) {
          report.reporterName = cleanName;
        }
      }
      _enqueueDbWrite(() => _db.syncReporterName(student.nim!, cleanName));
    }

    notifyListeners();
    return true;
  }

  bool addTechnician({
    required String name,
    required String employeeId,
    String specialty = '',
    String? initialPassword,
  }) {
    if (!_isAdmin) return false;
    final cleanId = employeeId.trim();
    final cleanName = name.trim();
    if (cleanId.isEmpty || cleanName.isEmpty) return false;
    final exists = _users.any(
      (u) =>
          u.username.toLowerCase() == cleanId.toLowerCase() ||
          (u.nim != null && u.nim!.toLowerCase() == cleanId.toLowerCase()),
    );
    if (exists) return false;

    final rawPass = (initialPassword != null && initialPassword.trim().length >= 4)
        ? initialPassword.trim()
        : cleanId;
    final newTech = AppUser(
      id: _nextId('u_tech'),
      username: cleanId,
      password: PasswordSecurity.hash(rawPass),
      role: UserRole.teknisi,
      name: cleanName,
      prodi: specialty.trim().isEmpty ? null : specialty.trim(),
    );

    _users.add(newTech);
    _enqueueDbWrite(() => _db.insertUser(newTech));
    notifyListeners();
    return true;
  }

  bool updateTechnician({
    required String id,
    required String name,
    String? specialty,
    String? newPassword,
  }) {
    if (!_isAdmin) return false;
    final tech = _users.where((u) => u.id == id && u.isTeknisi).firstOrNull;
    if (tech == null) return false;

    final cleanPass = newPassword?.trim();
    if (cleanPass != null && cleanPass.isNotEmpty && cleanPass.length < 4) {
      return false;
    }

    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;
    tech.name = cleanName;
    if (specialty != null) {
      tech.prodi = specialty.trim().isEmpty ? null : specialty.trim();
    }
    if (cleanPass != null && cleanPass.isNotEmpty) {
      tech.password = PasswordSecurity.hash(cleanPass);
    }
    _enqueueDbWrite(() => _db.updateUser(tech));
    notifyListeners();
    return true;
  }

  bool setStudentPassword(String id, String newPassword) =>
      setAccountPassword(id, newPassword);

  bool setAccountPassword(String id, String newPassword) {
    if (!_isAdmin) return false;
    final target = _users.where((u) => u.id == id).firstOrNull;
    if (target == null) return false;
    final cleanPass = newPassword.trim();
    if (cleanPass.length < 4) return false;
    final hashed = PasswordSecurity.hash(cleanPass);
    target.password = hashed;
    _enqueueDbWrite(() => _db.updateUserPassword(id, hashed));
    notifyListeners();
    return true;
  }

  bool resetStudentPassword(String id) => resetAccountPassword(id);

  bool resetAccountPassword(String id) {
    if (!_isAdmin) return false;
    final target = _users.where((u) => u.id == id).firstOrNull;
    if (target == null) return false;
    final defaultPass = target.nim ?? target.username;
    final hashed = PasswordSecurity.hash(defaultPass);
    target.password = hashed;
    _enqueueDbWrite(() => _db.updateUserPassword(id, hashed));
    notifyListeners();
    return true;
  }

  void deleteStudent(String id) => deleteAccount(id);

  void deleteAccount(String id) {
    if (!_isAdmin) return;
    final target = _users.where((u) => u.id == id).firstOrNull;
    if (target == null || target.isAdmin || target.id == _currentUser?.id) return;
    _users.removeWhere((u) => u.id == id);
    _enqueueDbWrite(() => _db.deleteUser(id));
    notifyListeners();
  }

  // Manajemen master gedung (admin)
  bool addBuilding(String name) {
    if (!_isAdmin) return false;
    final clean = name.trim();
    if (clean.isEmpty) return false;
    final exists = _buildings.any((b) => b.toLowerCase() == clean.toLowerCase());
    if (exists) return false;
    final sortOrder = _buildings.length;
    _buildings.add(clean);
    _enqueueDbWrite(() => _db.insertBuilding(clean, sortOrder));
    notifyListeners();
    return true;
  }

  bool updateBuilding(String oldName, String newName) {
    if (!_isAdmin) return false;
    final clean = newName.trim();
    if (clean.isEmpty) return false;
    final idx = _buildings.indexOf(oldName);
    if (idx == -1) return false;

    if (oldName.toLowerCase() != clean.toLowerCase() &&
        _buildings.any((b) => b.toLowerCase() == clean.toLowerCase())) {
      return false;
    }

    _buildings[idx] = clean;
    for (final report in _reports) {
      if (report.building == oldName) {
        report.building = clean;
      }
    }
    _enqueueDbWrite(() => _db.renameBuilding(oldName, clean));
    notifyListeners();
    return true;
  }

  bool deleteBuilding(String name) {
    if (!_isAdmin) return false;
    if (_buildings.length <= 1) return false; // Minimal ada 1 gedung tersisa
    final removed = _buildings.remove(name);
    if (removed) {
      _enqueueDbWrite(() => _db.deleteBuilding(name));
      notifyListeners();
    }
    return removed;
  }

  // Manajemen master kategori fasilitas (admin)
  bool addCategory({required String name, IconData icon = Icons.category_outlined}) {
    if (!_isAdmin) return false;
    final clean = name.trim();
    if (clean.isEmpty) return false;
    final exists = _categories.any((c) => c.name.toLowerCase() == clean.toLowerCase());
    if (exists) return false;

    final id = _nextId('cat');
    final category = FacilityCategory(id: id, name: clean, icon: icon);
    final sortOrder = _categories.length;
    _categories.add(category);
    _enqueueDbWrite(() => _db.insertCategory(category, sortOrder));
    notifyListeners();
    return true;
  }

  bool updateCategory({required String id, required String newName, IconData? newIcon}) {
    if (!_isAdmin) return false;
    final clean = newName.trim();
    if (clean.isEmpty) return false;
    final idx = _categories.indexWhere((c) => c.id == id);
    if (idx == -1) return false;
    final duplicate = _categories.any(
      (c) => c.id != id && c.name.toLowerCase() == clean.toLowerCase(),
    );
    if (duplicate) return false;

    final oldCat = _categories[idx];
    final updatedCategory = FacilityCategory(
      id: id,
      name: clean,
      icon: newIcon ?? oldCat.icon,
    );
    _categories[idx] = updatedCategory;

    // Sinkronisasi nama kategori pada laporan
    for (final report in _reports) {
      if (report.categoryId == id) {
        report.categoryName = clean;
      }
    }
    _enqueueDbWrite(() => _db.updateCategory(updatedCategory));
    notifyListeners();
    return true;
  }

  bool deleteCategory(String id) {
    if (!_isAdmin) return false;
    if (_categories.length <= 1) return false; // Minimal ada 1 kategori tersisa
    final initialLength = _categories.length;
    _categories.removeWhere((c) => c.id == id);
    if (_categories.length < initialLength) {
      _enqueueDbWrite(() => _db.deleteCategory(id));
      notifyListeners();
      return true;
    }
    return false;
  }

  void markNotificationsAsRead() {
    final scope = _currentScope;
    if (scope.isEmpty) return;
    for (final n in _notifications) {
      if (_isVisibleToCurrentUser(n)) {
        n.isRead = true;
      }
    }
    _enqueueDbWrite(() => _db.markAllNotificationsRead(scope));
    notifyListeners();
  }

  void markNotificationAsRead(String id) {
    for (final n in _notifications) {
      if (n.id == id && _isVisibleToCurrentUser(n)) {
        n.isRead = true;
        _enqueueDbWrite(() => _db.markNotificationRead(id));
      }
    }
    notifyListeners();
  }

  // Pelaporan fasilitas
  String _nextReportCode(int year) {
    final prefix = 'LP-$year-';
    var maxSeq = _reports.length;
    for (final r in _reports) {
      if (r.code.startsWith(prefix)) {
        final parsed = int.tryParse(r.code.substring(prefix.length));
        if (parsed != null && parsed > maxSeq) {
          maxSeq = parsed;
        }
      }
    }
    return '$prefix${(maxSeq + 1).toString().padLeft(4, '0')}';
  }

  FacilityReport createReport({
    required String categoryId,
    required String categoryName,
    required String building,
    required String room, // Deskripsi bebas ruangan / area
    required String title,
    required String description,
    List<String> photos = const [],
  }) {
    final user = _currentUser;
    if (user == null) {
      throw StateError('Pengguna harus login untuk membuat laporan.');
    }

    final now = DateTime.now();
    final code = _nextReportCode(now.year);

    final reporterName = user.name;
    final reporterNim = user.nim ?? user.username;

    final newReport = FacilityReport(
      id: _nextId('rep'),
      code: code,
      reporterName: reporterName,
      reporterNim: reporterNim,
      categoryId: categoryId,
      categoryName: categoryName,
      building: building,
      room: room,
      title: title,
      description: description,
      status: ReportStatus.dilaporkan,
      photos: List<String>.from(photos),
      proofPhotos: <String>[],
      createdAt: now,
      updatedAt: now,
      timeline: [
        ReportTimelineEntry(
          status: ReportStatus.dilaporkan,
          actor: '$reporterName ($reporterNim)',
          role: 'Mahasiswa Pelapor',
          note: 'Laporan kerusakan fasilitas berhasil dikirim ke unit sarpras.',
          timestamp: now,
        ),
      ],
    );

    final adminNotif = InAppNotification(
      id: _nextId('notif'),
      reportCode: code,
      title: 'Laporan Baru $code',
      message: '$reporterName melaporkan "$title" di $building - $room.',
      timestamp: now,
      recipientScope: 'admin',
      isPopupShown: false,
    );

    _reports.insert(0, newReport);
    _notifications.insert(0, adminNotif);

    final initialTimeline = List<ReportTimelineEntry>.from(newReport.timeline);
    _enqueueDbWrite(
      () => _db.insertReportWithTimelineAndNotification(
        report: newReport,
        timelineEntries: initialTimeline,
        notification: adminNotif,
      ),
    );

    _emitRealtimeNotifications([adminNotif]);
    notifyListeners();
    return newReport;
  }

  List<FacilityReport> findSimilarActiveReports({
    required String building,
    required String categoryId,
  }) {
    return _reports.where((r) {
      final isSameBuilding = r.building == building;
      final isSameCategory = r.categoryId == categoryId;
      final isActive = !r.isTrulyCompleted && r.status != ReportStatus.ditolak;
      return isSameBuilding && isSameCategory && isActive;
    }).toList();
  }

  bool hasSupportedReport(String reportId) {
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null) return false;
    final voterKey = _currentUser?.nim ?? _currentUser?.id;
    if (voterKey == null) return false;
    return report.reporterNim == voterKey || report.supporterNims.contains(voterKey);
  }

  bool supportExistingReport(String reportId) {
    final user = _currentUser;
    if (user == null) return false;
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null) return false;

    final voterKey = user.nim ?? user.id;
    if (report.reporterNim == voterKey || report.supporterNims.contains(voterKey)) {
      return false;
    }
    report.supporterNims.add(voterKey);
    report.meTooCount += 1;
    report.updatedAt = DateTime.now();

    final notif = InAppNotification(
      id: _nextId('notif_sup'),
      reportCode: report.code,
      title: 'Kamu Ikut Memantau ${report.code}',
      message: 'Kamu menambahkan dukungan untuk kendala di ${report.room}. Update progres akan otomatis kamu terima.',
      timestamp: DateTime.now(),
      recipientScope: 'nim:${user.nim ?? user.username}',
      isPopupShown: true,
    );

    _notifications.insert(0, notif);

    _enqueueDbWrite(
      () => _db.updateReportAndAppendEvents(
        report: report,
        newNotifications: [notif],
      ),
    );

    notifyListeners();
    return true;
  }

  bool claimReportByTechnician({
    required String reportId,
    required String technicianName,
    required String note,
  }) {
    if (!_isTeknisi) return false;
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null || report.status != ReportStatus.diproses) return false;

    final cleanTech = technicianName.trim();
    final cleanNote = note.trim();
    if (cleanTech.isEmpty || cleanNote.isEmpty) return false;

    final now = DateTime.now();
    final techAccountName = _currentUser?.name ?? 'Teknisi Sarpras';
    report.assignedTechnician = cleanTech;
    report.updatedAt = now;

    final timelineEntry = ReportTimelineEntry(
      status: ReportStatus.diproses,
      actor: techAccountName,
      role: 'Teknisi Sarpras UM',
      note: 'Ditangani oleh $cleanTech: $cleanNote',
      timestamp: now,
    );
    report.timeline.add(timelineEntry);

    final targetNims = <String>{
      report.reporterNim,
      ...report.supporterNims,
    };
    final createdNotifs = <InAppNotification>[
      for (final nim in targetNims)
        InAppNotification(
          id: _nextId('notif_claim'),
          reportCode: report.code,
          title: 'Teknisi Ditugaskan (${report.code})',
          message: '$cleanTech mulai menangani laporan ini: $cleanNote',
          timestamp: now,
          recipientScope: 'nim:$nim',
          isPopupShown: false,
        ),
      InAppNotification(
        id: _nextId('notif_claim_adm'),
        reportCode: report.code,
        title: 'Tugas Diambil ${report.code}',
        message: '$techAccountName menunjuk pelaksana $cleanTech: $cleanNote',
        timestamp: now,
        recipientScope: 'admin',
        isPopupShown: false,
      ),
    ];

    for (final notif in createdNotifs.reversed) {
      _notifications.insert(0, notif);
    }

    _enqueueDbWrite(
      () => _db.updateReportAndAppendEvents(
        report: report,
        newTimelineEntry: timelineEntry,
        newNotifications: createdNotifs,
      ),
    );

    _emitRealtimeNotifications(createdNotifs);
    notifyListeners();
    return true;
  }

  bool updateReportStatus({
    required String reportId,
    required ReportStatus nextStatus,
    required String note,
    String? assignedTechnician,
    String? proofPhotoUrl,
    bool clearProofPhotos = false,
  }) {
    final user = _currentUser;
    if (user == null || user.isMahasiswa) return false;
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null) return false;

    if (user.isAdmin) {
      if (report.status != ReportStatus.dilaporkan) return false;
      if (nextStatus != ReportStatus.diproses && nextStatus != ReportStatus.ditolak) {
        return false;
      }
    } else if (user.isTeknisi) {
      final isValidFromDiproses =
          report.status == ReportStatus.diproses && nextStatus == ReportStatus.diperbaiki;
      final isValidFromDiperbaiki =
          report.status == ReportStatus.diperbaiki && nextStatus == ReportStatus.selesai;
      if (!isValidFromDiproses && !isValidFromDiperbaiki) return false;
    }

    final now = DateTime.now();

    report.status = nextStatus;
    report.updatedAt = now;

    if (user.isTeknisi &&
        assignedTechnician != null &&
        assignedTechnician.trim().isNotEmpty) {
      report.assignedTechnician = assignedTechnician.trim();
    }
    if (clearProofPhotos) {
      report.proofPhotos.clear();
    }
    final cleanProofUrl = proofPhotoUrl?.trim();
    if (cleanProofUrl != null &&
        cleanProofUrl.isNotEmpty &&
        !report.proofPhotos.contains(cleanProofUrl)) {
      report.proofPhotos.add(cleanProofUrl);
    }
    report.isStudentConfirmed = false;
    report.resolvedAt = null;

    final actorName = user.name;
    final actorRole = user.isTeknisi ? 'Teknisi Sarpras UM' : 'Unit Sarana & Prasarana UM';

    final timelineEntry = ReportTimelineEntry(
      status: nextStatus,
      actor: actorName,
      role: actorRole,
      note: note,
      timestamp: now,
      proofPhotoUrl: (cleanProofUrl != null && cleanProofUrl.isNotEmpty) ? cleanProofUrl : null,
    );
    report.timeline.add(timelineEntry);

    final targetNims = <String>{
      report.reporterNim,
      ...report.supporterNims,
    };
    final createdNotifs = <InAppNotification>[
      for (final nim in targetNims)
        InAppNotification(
          id: _nextId('notif_stat'),
          reportCode: report.code,
          title: 'Status ${report.code}: ${nextStatus.label}',
          message: note,
          timestamp: now,
          recipientScope: 'nim:$nim',
          isPopupShown: false,
        ),
      if (user.isAdmin && nextStatus == ReportStatus.diproses)
        InAppNotification(
          id: _nextId('notif_tech_in'),
          reportCode: report.code,
          title: 'Tugas Baru ${report.code}',
          message: '${report.title} (${report.building} - ${report.room}): $note',
          timestamp: now,
          recipientScope: 'teknisi',
          isPopupShown: false,
        ),
      if (user.isTeknisi)
        InAppNotification(
          id: _nextId('notif_adm_mon'),
          reportCode: report.code,
          title: 'Progres Teknisi ${report.code}: ${nextStatus.label}',
          message: '${report.assignedTechnician ?? actorName}: $note',
          timestamp: now,
          recipientScope: 'admin',
          isPopupShown: false,
        ),
    ];

    for (final notif in createdNotifs.reversed) {
      _notifications.insert(0, notif);
    }

    _enqueueDbWrite(
      () => _db.updateReportAndAppendEvents(
        report: report,
        newTimelineEntry: timelineEntry,
        newNotifications: createdNotifs,
      ),
    );

    _emitRealtimeNotifications(createdNotifs);
    notifyListeners();
    return true;
  }

  bool completeReportByStudent({
    required String reportId,
    required int rating,
    required String comment,
  }) {
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null || !isReportOwner(report)) return false;
    final now = DateTime.now();

    report.status = ReportStatus.selesai;
    report.isStudentConfirmed = true;
    report.resolvedAt = now;
    report.updatedAt = now;
    report.rating = rating;
    report.ratingComment = comment;

    final studentName = _currentUser!.name;

    final timelineEntry = ReportTimelineEntry(
      status: ReportStatus.selesai,
      actor: studentName,
      role: 'Mahasiswa Pelapor',
      note: 'Dikonfirmasi selesai oleh mahasiswa dengan rating $rating bintang: "$comment"',
      timestamp: now,
    );
    report.timeline.add(timelineEntry);

    final notif = InAppNotification(
      id: _nextId('notif_rate'),
      reportCode: report.code,
      title: 'Laporan ${report.code} Ditutup Pelapor',
      message: '$studentName mengonfirmasi selesai ($rating/5 bintang): "$comment"',
      timestamp: now,
      recipientScope: 'admin',
      isPopupShown: false,
    );
    _notifications.insert(0, notif);

    _enqueueDbWrite(
      () => _db.updateReportAndAppendEvents(
        report: report,
        newTimelineEntry: timelineEntry,
        newNotifications: [notif],
      ),
    );

    _emitRealtimeNotifications([notif]);
    notifyListeners();
    return true;
  }

  bool rateReportByStudent({
    required String reportId,
    required int rating,
    required String comment,
  }) {
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null || !isReportOwner(report)) return false;
    final now = DateTime.now();

    report.rating = rating;
    report.ratingComment = comment;
    report.updatedAt = now;

    final studentName = _currentUser!.name;

    final timelineEntry = ReportTimelineEntry(
      status: report.status,
      actor: studentName,
      role: 'Mahasiswa Pelapor',
      note: 'Ulasan kepuasan fasilitas ($rating bintang): "$comment"',
      timestamp: now,
    );
    report.timeline.add(timelineEntry);

    final notif = InAppNotification(
      id: _nextId('notif_rate'),
      reportCode: report.code,
      title: 'Ulasan Baru ${report.code}',
      message: '$studentName memberi $rating/5 bintang: "$comment"',
      timestamp: now,
      recipientScope: 'admin',
      isPopupShown: false,
    );
    _notifications.insert(0, notif);

    _enqueueDbWrite(
      () => _db.updateReportAndAppendEvents(
        report: report,
        newTimelineEntry: timelineEntry,
        newNotifications: [notif],
      ),
    );

    _emitRealtimeNotifications([notif]);
    notifyListeners();
    return true;
  }

  bool reopenReportByStudent({
    required String reportId,
    required String reason,
  }) {
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null || !isReportOwner(report)) return false;
    final now = DateTime.now();

    report.status = ReportStatus.diproses;
    report.isStudentConfirmed = false;
    report.resolvedAt = null;
    report.updatedAt = now;

    final studentName = _currentUser!.name;

    final timelineEntry = ReportTimelineEntry(
      status: ReportStatus.diproses,
      actor: studentName,
      role: 'Mahasiswa Pelapor',
      note: 'Laporan dibuka kembali oleh pelapor (Reopen). Alasan: $reason',
      timestamp: now,
    );
    report.timeline.add(timelineEntry);

    final newNotifs = [
      InAppNotification(
        id: _nextId('notif_reopen'),
        reportCode: report.code,
        title: 'Laporan ${report.code} Dibuka Kembali',
        message: '$studentName mengajukan reopen: $reason',
        timestamp: now,
        recipientScope: 'admin',
        isPopupShown: false,
      ),
      InAppNotification(
        id: _nextId('notif_reopen_tech'),
        reportCode: report.code,
        title: 'Reopen Tugas ${report.code}',
        message: '$studentName mengajukan perbaikan ulang: $reason',
        timestamp: now,
        recipientScope: 'teknisi',
        isPopupShown: false,
      ),
    ];
    for (final notif in newNotifs.reversed) {
      _notifications.insert(0, notif);
    }

    _enqueueDbWrite(
      () => _db.updateReportAndAppendEvents(
        report: report,
        newTimelineEntry: timelineEntry,
        newNotifications: newNotifs,
      ),
    );

    _emitRealtimeNotifications(newNotifs);
    notifyListeners();
    return true;
  }

  bool cancelReportByStudent(String reportId) {
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null || !isReportOwner(report)) return false;
    if (report.status == ReportStatus.dilaporkan) {
      final now = DateTime.now();
      report.status = ReportStatus.ditolak;
      report.resolvedAt = null;
      report.updatedAt = now;
      final timelineEntry = ReportTimelineEntry(
        status: ReportStatus.ditolak,
        actor: _currentUser!.name,
        role: 'Mahasiswa Pelapor',
        note: 'Laporan dibatalkan sendiri oleh mahasiswa pelapor.',
        timestamp: now,
      );
      report.timeline.add(timelineEntry);
      _enqueueDbWrite(
        () => _db.updateReportAndAppendEvents(
          report: report,
          newTimelineEntry: timelineEntry,
        ),
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  int get totalReports => _reports.length;
  int get activeReports =>
      _reports.where((r) => !r.isTrulyCompleted && r.status != ReportStatus.ditolak).length;
  int get completedReports => _reports.where((r) => r.isTrulyCompleted).length;
  int get inProgressReports => _reports.where((r) => r.status == ReportStatus.diproses).length;
  int get waitingReports => _reports.where((r) => r.status == ReportStatus.dilaporkan).length;
  int get fixedReports => _reports.where((r) => r.status == ReportStatus.diperbaiki).length;

  double get averageRating {
    final rated = _reports.where((r) => r.rating != null).toList();
    if (rated.isEmpty) return 0.0;
    final total = rated.fold<int>(0, (sum, r) => sum + (r.rating ?? 0));
    return total / rated.length;
  }
}
