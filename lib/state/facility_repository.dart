import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';

class FacilityRepository extends ChangeNotifier {
  final List<AppUser> _users = [];
  final List<FacilityReport> _reports = [];
  final List<InAppNotification> _notifications = [];
  final List<String> _buildings = [];
  final List<FacilityCategory> _categories = [];

  AppUser? _currentUser;
  bool _isRememberLogin = false;
  String? _savedUsername;
  String? _savedPassword;

  FacilityRepository() {
    _users.addAll(FacilityMockData.initialUsers());
    _reports.addAll(FacilityMockData.initialReports());
    _notifications.addAll(FacilityMockData.initialNotifications());
    _buildings.addAll(FacilityMockData.buildings);
    _categories.addAll(FacilityMockData.categories);
    // Aplikasi selalu mulai dari halaman Login terlebih dahulu
    _currentUser = null;
  }

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  UserRole get currentRole => _currentUser?.role ?? UserRole.mahasiswa;

  bool get isRememberLogin => _isRememberLogin;
  String? get savedUsername => _savedUsername;
  String? get savedPassword => _savedPassword;

  List<AppUser> get allUsers => List.unmodifiable(_users);
  List<AppUser> get students => List.unmodifiable(_users.where((u) => u.isMahasiswa).toList());
  List<FacilityReport> get reports => List.unmodifiable(_reports);
  List<InAppNotification> get notifications => List.unmodifiable(_notifications);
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

  int get unreadNotificationCount => _notifications.where((n) => !n.isRead).length;

  // ==========================================
  // AUTENTIKASI & PASSWORD
  // ==========================================
  Future<void> initPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isRememberLogin = prefs.getBool('cc_remember_login') ?? false;
      _savedUsername = prefs.getString('cc_saved_username');
      _savedPassword = prefs.getString('cc_saved_password');
      notifyListeners();
    } catch (_) {}
  }

  LoginStatus _lastLoginStatus = LoginStatus.success;
  LoginStatus get lastLoginStatus => _lastLoginStatus;

  Future<LoginStatus> loginDetailed(
    String username,
    String password, {
    bool rememberLogin = false,
  }) async {
    final cleanUsername = username.trim().toLowerCase();
    final cleanPassword = password.trim();

    final user = _users.cast<AppUser?>().firstWhere(
      (u) =>
          u?.username.toLowerCase() == cleanUsername ||
          (u?.nim != null && u?.nim!.toLowerCase() == cleanUsername),
      orElse: () => null,
    );

    if (user == null) {
      _lastLoginStatus = LoginStatus.nimSalah;
      return LoginStatus.nimSalah;
    }

    if (user.password != cleanPassword) {
      _lastLoginStatus = LoginStatus.passwordSalah;
      return LoginStatus.passwordSalah;
    }

    _currentUser = user;
    _isRememberLogin = rememberLogin;
    _lastLoginStatus = LoginStatus.success;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (rememberLogin) {
        await prefs.setBool('cc_remember_login', true);
        await prefs.setString('cc_saved_username', username.trim());
        await prefs.setString('cc_saved_password', password.trim());
        _savedUsername = username.trim();
        _savedPassword = password.trim();
      } else {
        await prefs.remove('cc_remember_login');
        await prefs.remove('cc_saved_username');
        await prefs.remove('cc_saved_password');
        _savedUsername = null;
        _savedPassword = null;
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
    if (_currentUser!.password != oldPassword) return false;

    _currentUser!.password = newPassword;
    notifyListeners();
    return true;
  }

  // ==========================================
  // MANAJEMEN MAHASISWA OLEH ADMIN
  // ==========================================
  bool addStudent({
    required String name,
    required String nim,
    required String kelas,
    required String prodi,
  }) {
    final cleanNim = nim.trim();
    final exists = _users.any((u) => u.username == cleanNim || u.nim == cleanNim);
    if (exists) return false;

    // Password default adalah NIM sesuai instruksi
    final newStudent = AppUser(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      username: cleanNim,
      password: cleanNim,
      role: UserRole.mahasiswa,
      name: name.trim(),
      nim: cleanNim,
      kelas: kelas.trim().toUpperCase(),
      prodi: prodi.trim(),
    );

    _users.add(newStudent);
    notifyListeners();
    return true;
  }

  bool updateStudent({
    required String id,
    required String name,
    required String kelas,
    required String prodi,
    String? newPassword,
  }) {
    try {
      final student = _users.firstWhere((u) => u.id == id);
      student.name = name.trim();
      student.kelas = kelas.trim().toUpperCase();
      student.prodi = prodi.trim();
      if (newPassword != null && newPassword.trim().isNotEmpty) {
        student.password = newPassword.trim();
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool setStudentPassword(String id, String newPassword) {
    try {
      final student = _users.firstWhere((u) => u.id == id);
      student.password = newPassword.trim();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool resetStudentPassword(String id) {
    try {
      final student = _users.firstWhere((u) => u.id == id);
      if (student.nim != null) {
        student.password = student.nim!;
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  void deleteStudent(String id) {
    _users.removeWhere((u) => u.id == id);
    notifyListeners();
  }

  // ==========================================
  // MANAJEMEN MASTER GEDUNG (ADMIN)
  // ==========================================
  bool addBuilding(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return false;
    final exists = _buildings.any((b) => b.toLowerCase() == clean.toLowerCase());
    if (exists) return false;
    _buildings.add(clean);
    notifyListeners();
    return true;
  }

  bool updateBuilding(String oldName, String newName) {
    final clean = newName.trim();
    if (clean.isEmpty) return false;
    final idx = _buildings.indexOf(oldName);
    if (idx == -1) return false;

    if (oldName.toLowerCase() != clean.toLowerCase() &&
        _buildings.any((b) => b.toLowerCase() == clean.toLowerCase())) {
      return false;
    }

    _buildings[idx] = clean;
    // Sinkronisasi laporan yang merujuk ke gedung lama
    for (int i = 0; i < _reports.length; i++) {
      if (_reports[i].building == oldName) {
        _reports[i] = FacilityReport(
          id: _reports[i].id,
          code: _reports[i].code,
          reporterName: _reports[i].reporterName,
          reporterNim: _reports[i].reporterNim,
          categoryId: _reports[i].categoryId,
          categoryName: _reports[i].categoryName,
          building: clean,
          room: _reports[i].room,
          title: _reports[i].title,
          description: _reports[i].description,
          priority: _reports[i].priority,
          status: _reports[i].status,
          assignedTechnician: _reports[i].assignedTechnician,
          photos: _reports[i].photos,
          proofPhotos: _reports[i].proofPhotos,
          createdAt: _reports[i].createdAt,
          updatedAt: _reports[i].updatedAt,
          resolvedAt: _reports[i].resolvedAt,
          timeline: _reports[i].timeline,
          rating: _reports[i].rating,
          ratingComment: _reports[i].ratingComment,
          meTooCount: _reports[i].meTooCount,
        );
      }
    }
    notifyListeners();
    return true;
  }

  bool deleteBuilding(String name) {
    if (_buildings.length <= 1) return false; // Minimal ada 1 gedung tersisa
    final removed = _buildings.remove(name);
    if (removed) {
      notifyListeners();
    }
    return removed;
  }

  // ==========================================
  // MANAJEMEN MASTER KATEGORI FASILITAS (ADMIN)
  // ==========================================
  bool addCategory({required String name, IconData icon = Icons.category_outlined}) {
    final clean = name.trim();
    if (clean.isEmpty) return false;
    final exists = _categories.any((c) => c.name.toLowerCase() == clean.toLowerCase());
    if (exists) return false;

    final id = 'cat_${DateTime.now().millisecondsSinceEpoch}';
    _categories.add(FacilityCategory(id: id, name: clean, icon: icon));
    notifyListeners();
    return true;
  }

  bool updateCategory({required String id, required String newName, IconData? newIcon}) {
    final clean = newName.trim();
    if (clean.isEmpty) return false;
    final idx = _categories.indexWhere((c) => c.id == id);
    if (idx == -1) return false;

    final oldCat = _categories[idx];
    _categories[idx] = FacilityCategory(
      id: id,
      name: clean,
      icon: newIcon ?? oldCat.icon,
    );

    // Sinkronisasi nama kategori pada laporan
    for (int i = 0; i < _reports.length; i++) {
      if (_reports[i].categoryId == id) {
        _reports[i] = FacilityReport(
          id: _reports[i].id,
          code: _reports[i].code,
          reporterName: _reports[i].reporterName,
          reporterNim: _reports[i].reporterNim,
          categoryId: id,
          categoryName: clean,
          building: _reports[i].building,
          room: _reports[i].room,
          title: _reports[i].title,
          description: _reports[i].description,
          priority: _reports[i].priority,
          status: _reports[i].status,
          assignedTechnician: _reports[i].assignedTechnician,
          photos: _reports[i].photos,
          proofPhotos: _reports[i].proofPhotos,
          createdAt: _reports[i].createdAt,
          updatedAt: _reports[i].updatedAt,
          resolvedAt: _reports[i].resolvedAt,
          timeline: _reports[i].timeline,
          rating: _reports[i].rating,
          ratingComment: _reports[i].ratingComment,
          meTooCount: _reports[i].meTooCount,
        );
      }
    }
    notifyListeners();
    return true;
  }

  bool deleteCategory(String id) {
    if (_categories.length <= 1) return false; // Minimal ada 1 kategori tersisa
    final initialLength = _categories.length;
    _categories.removeWhere((c) => c.id == id);
    if (_categories.length < initialLength) {
      notifyListeners();
      return true;
    }
    return false;
  }

  void markNotificationsAsRead() {
    for (var n in _notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  // ==========================================
  // PELAPORAN FASILITAS
  // ==========================================
  FacilityReport createReport({
    required String categoryId,
    required String categoryName,
    required String building,
    required String room, // Deskripsi bebas ruangan / area
    required String title,
    required String description,
    ReportPriority priority = ReportPriority.sedang,
    List<String> photos = const [],
  }) {
    final now = DateTime.now();
    final nextNumber = (_reports.length + 1).toString().padLeft(4, '0');
    final code = 'LP-${now.year}-$nextNumber';

    final reporterName = _currentUser?.name ?? 'Mahasiswa Universitas Mulia';
    final reporterNim = _currentUser?.nim ?? '2411001';

    final newReport = FacilityReport(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      code: code,
      reporterName: reporterName,
      reporterNim: reporterNim,
      categoryId: categoryId,
      categoryName: categoryName,
      building: building,
      room: room,
      title: title,
      description: description,
      priority: priority,
      status: ReportStatus.dilaporkan,
      photos: photos,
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

    _reports.insert(0, newReport);

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: code,
        title: 'Laporan $code Diterima',
        message: 'Laporan kerusakan "$title" di $room berhasil terdaftar.',
        timestamp: now,
      ),
    );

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
      final isActive = r.status != ReportStatus.selesai && r.status != ReportStatus.ditolak;
      return isSameBuilding && isSameCategory && isActive;
    }).toList();
  }

  void supportExistingReport(String reportId) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    report.meTooCount += 1;
    report.updatedAt = DateTime.now();

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_sup_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Kamu Ikut Memantau ${report.code}',
        message: 'Kamu menambahkan dukungan untuk kendala di ${report.room}. Update progres akan otomatis kamu terima.',
        timestamp: DateTime.now(),
      ),
    );

    notifyListeners();
  }

  void updateReportStatus({
    required String reportId,
    required ReportStatus nextStatus,
    required String note,
    String? assignedTechnician,
    ReportPriority? priority,
    String? proofPhotoUrl,
  }) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    final now = DateTime.now();

    report.status = nextStatus;
    report.updatedAt = now;

    if (assignedTechnician != null && assignedTechnician.isNotEmpty) {
      report.assignedTechnician = assignedTechnician;
    }
    if (priority != null) {
      report.priority = priority;
    }
    if (proofPhotoUrl != null && proofPhotoUrl.isNotEmpty) {
      report.proofPhotos.add(proofPhotoUrl);
    }
    if (nextStatus == ReportStatus.selesai) {
      report.resolvedAt = now;
    }

    final adminActor = _currentUser?.name ?? 'Admin Sarpras UM';

    report.timeline.add(
      ReportTimelineEntry(
        status: nextStatus,
        actor: adminActor,
        role: 'Unit Sarana & Prasarana UM',
        note: note,
        timestamp: now,
        proofPhotoUrl: proofPhotoUrl,
      ),
    );

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_stat_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Status ${report.code}: ${nextStatus.label}',
        message: note,
        timestamp: now,
      ),
    );

    notifyListeners();
  }

  void completeReportByStudent({
    required String reportId,
    required int rating,
    required String comment,
  }) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    final now = DateTime.now();

    report.status = ReportStatus.selesai;
    report.resolvedAt = now;
    report.updatedAt = now;
    report.rating = rating;
    report.ratingComment = comment;

    final studentName = _currentUser?.name ?? 'Mahasiswa Pelapor';

    report.timeline.add(
      ReportTimelineEntry(
        status: ReportStatus.selesai,
        actor: studentName,
        role: 'Mahasiswa Pelapor',
        note: 'Dikonfirmasi selesai oleh mahasiswa dengan rating $rating bintang: "$comment"',
        timestamp: now,
      ),
    );

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_rate_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Laporan ${report.code} Ditutup',
        message: 'Terima kasih atas ulasan dan konfirmasi kamu.',
        timestamp: now,
      ),
    );

    notifyListeners();
  }

  void rateReportByStudent({
    required String reportId,
    required int rating,
    required String comment,
  }) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    final now = DateTime.now();

    report.rating = rating;
    report.ratingComment = comment;
    report.updatedAt = now;

    final studentName = _currentUser?.name ?? 'Mahasiswa Pelapor';

    report.timeline.add(
      ReportTimelineEntry(
        status: report.status,
        actor: studentName,
        role: 'Mahasiswa Pelapor',
        note: 'Ulasan kepuasan fasilitas ($rating bintang): "$comment"',
        timestamp: now,
      ),
    );

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_rate_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Ulasan Laporan ${report.code}',
        message: 'Ulasan fasilitas kamu berhasil disimpan. Terima kasih!',
        timestamp: now,
      ),
    );

    notifyListeners();
  }

  void reopenReportByStudent({
    required String reportId,
    required String reason,
  }) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    final now = DateTime.now();

    report.status = ReportStatus.diproses;
    report.updatedAt = now;

    final studentName = _currentUser?.name ?? 'Mahasiswa Pelapor';

    report.timeline.add(
      ReportTimelineEntry(
        status: ReportStatus.diproses,
        actor: studentName,
        role: 'Mahasiswa Pelapor',
        note: 'Laporan dibuka kembali oleh pelapor (Reopen). Alasan: $reason',
        timestamp: now,
      ),
    );

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_reopen_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Laporan ${report.code} Dibuka Kembali',
        message: 'Laporan telah dikembalikan ke tim sarpras untuk penanganan ulang.',
        timestamp: now,
      ),
    );

    notifyListeners();
  }

  void cancelReportByStudent(String reportId) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    if (report.status == ReportStatus.dilaporkan) {
      report.status = ReportStatus.ditolak;
      report.updatedAt = DateTime.now();
      report.timeline.add(
        ReportTimelineEntry(
          status: ReportStatus.ditolak,
          actor: _currentUser?.name ?? 'Mahasiswa Pelapor',
          role: 'Mahasiswa Pelapor',
          note: 'Laporan dibatalkan sendiri oleh mahasiswa pelapor.',
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }

  int get totalReports => _reports.length;
  int get activeReports => _reports.where((r) => r.status != ReportStatus.selesai && r.status != ReportStatus.ditolak).length;
  int get completedReports => _reports.where((r) => r.status == ReportStatus.selesai).length;
  int get inProgressReports => _reports.where((r) => r.status == ReportStatus.diproses).length;
  int get waitingReports => _reports.where((r) => r.status == ReportStatus.dilaporkan).length;
  int get fixedReports => _reports.where((r) => r.status == ReportStatus.diperbaiki).length;

  double get averageRating {
    final rated = _reports.where((r) => r.rating != null).toList();
    if (rated.isEmpty) return 4.5;
    final total = rated.fold<int>(0, (sum, r) => sum + (r.rating ?? 0));
    return total / rated.length;
  }
}
