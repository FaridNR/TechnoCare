import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/facility_database.dart';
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

  final Random _random = Random.secure();
  Future<void> _dbQueue = Future<void>.value();
  Timer? _refreshDebounce;
  StreamSubscription<dynamic>? _authSub;
  bool _isDbLoading = false;
  bool _isPasswordRecoveryPending = false;
  String? _lastDbError;
  String? _lastAuthError;
  int _idSequence = 0;

  int _failedLoginAttempts = 0;
  DateTime? _lockedUntil;

  AppUser? _currentUser;
  bool _isRememberLogin = false;
  String? _savedUsername;

  /// Data baru dimuat dari Supabase setelah login; sebelum itu semua daftar kosong.
  FacilityRepository({FacilityDatabase? database}) : _db = database ?? FacilityDatabase();

  String _nextId(String prefix) {
    _idSequence += 1;
    final salt = _random.nextInt(1 << 32).toRadixString(36);
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_idSequence}_$salt';
  }

  /// Perubahan tampil seketika di layar, lalu dikirim ke server berurutan di belakang.
  void _enqueueDbWrite(Future<void> Function() task) {
    _dbQueue = _dbQueue.then((_) async {
      try {
        await task();
      } catch (e) {
        debugPrint('Supabase write error: $e');
        if (isLoggedIn) {
          _lastDbError = e is BackendException
              ? e.message
              : 'Gagal menyimpan perubahan ke server. Periksa koneksi internet lalu tarik layar untuk memuat ulang.';
          notifyListeners();
        }
      }
    });
  }

  static bool _isLocalPhoto(String path) =>
      path.isNotEmpty && !path.startsWith('http') && !path.startsWith('assets/');

  bool get isDbLoading => _isDbLoading;
  bool get isPasswordRecoveryPending => _isPasswordRecoveryPending;
  String? get lastDbError => _lastDbError;
  String? get lastAuthError => _lastAuthError;
  void clearDbError() {
    if (_lastDbError != null) {
      _lastDbError = null;
      notifyListeners();
    }
  }

  /// Menunggu seluruh antrean penulisan ke server selesai.
  Future<void> flushDatabase() => _dbQueue;

  /// Menutup langganan Realtime dan listener Auth.
  Future<void> closeDatabase() async {
    _refreshDebounce?.cancel();
    await _authSub?.cancel();
    _authSub = null;
    await _dbQueue;
    await _db.unsubscribe();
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
  FacilityReport? findReportById(String reportId) =>
      _reports.where((r) => r.id == reportId).firstOrNull;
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

  // Memuat data dari Supabase

  Future<void> _loadSnapshot({bool notifyNewArrivals = false}) async {
    final snapshot = await _db.loadAll();
    final knownNotifIds = {for (final n in _notifications) n.id};

    // Objek lama dipertahankan (isinya diperbarui) agar layar yang sedang terbuka ikut terbarui.
    final existingUsers = {for (final u in _users) u.id: u};
    final mergedUsers = [
      for (final latest in snapshot.users)
        if (existingUsers[latest.id] case final existing?)
          existing
            ..username = latest.username
            ..name = latest.name
            ..nim = latest.nim
            ..prodi = latest.prodi
            ..email = latest.email
            ..phone = latest.phone
        else
          latest,
    ];
    _users
      ..clear()
      ..addAll(mergedUsers);
    _buildings
      ..clear()
      ..addAll(snapshot.buildings);
    _categories
      ..clear()
      ..addAll(snapshot.categories);

    final existingById = {for (final r in _reports) r.id: r};
    final merged = <FacilityReport>[];
    for (final latest in snapshot.reports) {
      final existing = existingById[latest.id];
      if (existing != null) {
        existing.syncFrom(latest);
        merged.add(existing);
      } else {
        merged.add(latest);
      }
    }
    _reports
      ..clear()
      ..addAll(merged);

    _notifications
      ..clear()
      ..addAll(snapshot.notifications);

    final currentId = _currentUser?.id;
    if (currentId != null) {
      _currentUser = _users.where((u) => u.id == currentId).firstOrNull;
    }

    if (notifyNewArrivals && _currentUser != null) {
      _emitRealtimeNotifications(
        snapshot.notifications
            .where((n) => !knownNotifIds.contains(n.id) && _isVisibleToCurrentUser(n))
            .toList(),
      );
    }
  }

  /// Memuat ulang data dari server (pull-to-refresh dan perubahan Realtime).
  Future<void> refresh() async {
    if (!isLoggedIn) return;
    await _dbQueue;
    if (!isLoggedIn) return;
    try {
      await _loadSnapshot(notifyNewArrivals: true);
    } catch (e) {
      debugPrint('Supabase refresh error: $e');
      _lastDbError = 'Gagal memuat data terbaru. Periksa koneksi internet kamu.';
    }
    notifyListeners();
  }

  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 400), refresh);
  }

  void _handlePasswordRecoveryEvent() {
    _isPasswordRecoveryPending = true;
    notifyListeners();
  }

  bool get _hasRecoveryUrlParams {
    final uri = Uri.base;
    return uri.queryParameters.containsKey('code') ||
        uri.fragment.contains('type=recovery');
  }

  Future<void> initPreferences() async {
    _isDbLoading = true;
    notifyListeners();
    try {
      _authSub ??= _db.listenPasswordRecovery(_handlePasswordRecoveryEvent);
      final prefs = await SharedPreferences.getInstance();
      _isRememberLogin = prefs.getBool('cc_remember_login') ?? false;
      _savedUsername = prefs.getString('cc_saved_username');
      // Hapus sisa password plaintext versi lama jika ada
      if (prefs.containsKey('cc_saved_password')) {
        await prefs.remove('cc_saved_password');
      }
      // Aplikasi selalu mulai dari halaman login kecuali saat membuka tautan reset password.
      if (_db.hasSession && !_isPasswordRecoveryPending && !_hasRecoveryUrlParams) {
        await _db.signOut();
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
    String identifier,
    String password, {
    bool rememberLogin = false,
  }) async {
    _lastAuthError = null;
    if (_lockedUntil != null && DateTime.now().isBefore(_lockedUntil!)) {
      _lastLoginStatus = LoginStatus.lockedOut;
      return LoginStatus.lockedOut;
    }

    // Tunggu logout sebelumnya selesai agar tidak menutup sesi yang baru.
    await _dbQueue;
    final cleanIdentifier = identifier.trim();
    final cleanPassword = password.trim();

    String? userId;
    try {
      userId = await _db.signIn(cleanIdentifier, cleanPassword);
    } on AuthFailureException catch (e) {
      _lastAuthError = e.message;
      _lastLoginStatus = e.status;
      return e.status;
    } catch (e) {
      debugPrint('Supabase sign in error: $e');
      _lastLoginStatus = LoginStatus.connectionError;
      return LoginStatus.connectionError;
    }

    AppUser? user;
    if (userId != null) {
      try {
        await _loadSnapshot();
        user = _users.where((u) => u.id == userId).firstOrNull;
      } catch (e) {
        debugPrint('Supabase load error: $e');
        await _db.signOut().catchError((_) {});
        _lastLoginStatus = LoginStatus.connectionError;
        return LoginStatus.connectionError;
      }
      // Akun Auth tanpa profil TechnoCare tidak boleh masuk.
      if (user == null) await _db.signOut().catchError((_) {});
    }

    if (user == null) {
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
    _lastDbError = null;
    _isPasswordRecoveryPending = false;
    _db.subscribe(_scheduleRefresh);

    _currentUser = user;
    _isRememberLogin = rememberLogin;
    _lastLoginStatus = LoginStatus.success;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cc_saved_password');
      if (rememberLogin) {
        await prefs.setBool('cc_remember_login', true);
        await prefs.setString('cc_saved_username', cleanIdentifier);
        _savedUsername = cleanIdentifier;
      } else {
        await prefs.remove('cc_remember_login');
        await prefs.remove('cc_saved_username');
        _savedUsername = null;
      }
    } catch (_) {}

    notifyListeners();
    return LoginStatus.success;
  }

  /// Registrasi mandiri mahasiswa (wajib @students.universitasmulia.ac.id) lalu kirim OTP ke email.
  /// Mengembalikan null jika berhasil, atau pesan error jika gagal.
  Future<String?> signUpStudent({
    required String name,
    required String nim,
    required String prodi,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      return 'Gunakan email resmi kampus @$studentEmailDomain.';
    }
    if (password.trim().length < minPasswordLength) {
      return 'Password minimal $minPasswordLength karakter.';
    }
    await _dbQueue;
    try {
      await _db.signUpStudent(
        name: name.trim(),
        nim: nim.trim(),
        prodi: prodi.trim(),
        email: cleanEmail,
        phone: phone.trim(),
        password: password.trim(),
      );
      return null;
    } on BackendException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Supabase sign up error: $e');
      return 'Server TechnoCare tidak bisa dihubungi. Periksa koneksi internet lalu coba lagi.';
    }
  }

  /// Verifikasi OTP email registrasi mahasiswa. Jika valid, langsung masuk ke aplikasi.
  /// Mengembalikan null jika berhasil, atau pesan error jika gagal.
  Future<String?> verifyStudentSignupOtp({
    required String email,
    required String token,
  }) async {
    await _dbQueue;
    try {
      final userId = await _db.verifySignupOtp(
        email: email.trim().toLowerCase(),
        token: token.trim(),
      );
      if (userId == null) {
        return 'Verifikasi OTP gagal. Silakan periksa kembali kode OTP kamu.';
      }
      await _loadSnapshot();
      final user = _users.where((u) => u.id == userId).firstOrNull;
      if (user == null) {
        await _db.signOut().catchError((_) {});
        return 'Profil mahasiswa belum siap. Coba login kembali.';
      }
      _failedLoginAttempts = 0;
      _lockedUntil = null;
      _lastDbError = null;
      _isPasswordRecoveryPending = false;
      _db.subscribe(_scheduleRefresh);
      _currentUser = user;
      notifyListeners();
      return null;
    } on BackendException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Supabase OTP verify error: $e');
      return 'Server TechnoCare tidak bisa dihubungi. Periksa koneksi internet lalu coba lagi.';
    }
  }

  /// Kirim ulang kode OTP pendaftaran ke email kampus mahasiswa.
  Future<String?> resendStudentSignupOtp(String email) async {
    await _dbQueue;
    try {
      await _db.resendSignupOtp(email.trim().toLowerCase());
      return null;
    } on BackendException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Supabase resend OTP error: $e');
      return 'Gagal mengirim ulang OTP. Periksa koneksi internet lalu coba lagi.';
    }
  }

  /// Kirim tautan reset password ke email kampus mahasiswa.
  Future<String?> requestPasswordReset(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      return 'Masukkan email resmi kampus @$studentEmailDomain.';
    }
    await _dbQueue;
    try {
      await _db.sendPasswordResetEmail(cleanEmail);
      return null;
    } on BackendException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Supabase reset password error: $e');
      return 'Gagal mengirim link reset password. Periksa koneksi internet lalu coba lagi.';
    }
  }

  /// Verifikasi kode OTP pemulihan password langsung di dalam aplikasi (tanpa deep link).
  Future<String?> verifyPasswordRecoveryOtp({
    required String email,
    required String token,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isCampusStudentEmail(cleanEmail)) {
      return 'Masukkan email resmi kampus @$studentEmailDomain.';
    }
    final cleanToken = token.trim();
    if (cleanToken.length < 6) {
      return 'Masukkan kode OTP 6 digit dari email kampusmu.';
    }
    await _dbQueue;
    try {
      await _db.verifyPasswordRecoveryOtp(email: cleanEmail, token: cleanToken);
      _isPasswordRecoveryPending = true;
      notifyListeners();
      return null;
    } on BackendException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Supabase recovery OTP verify error: $e');
      return 'Server TechnoCare tidak bisa dihubungi. Periksa koneksi internet lalu coba lagi.';
    }
  }

  /// Simpan password baru setelah pengguna membuka tautan pemulihan dari email.
  Future<String?> completePasswordRecovery(String newPassword) async {
    final cleanNew = newPassword.trim();
    if (cleanNew.length < minPasswordLength) {
      return 'Password baru minimal $minPasswordLength karakter.';
    }
    await _dbQueue;
    try {
      await _db.completePasswordRecovery(cleanNew);
      _isPasswordRecoveryPending = false;
      _currentUser = null;
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Supabase complete recovery error: $e');
      return 'Gagal menyimpan password baru. Tautan reset mungkin sudah kedaluwarsa, silakan minta tautan baru.';
    }
  }

  void cancelPasswordRecovery() {
    _isPasswordRecoveryPending = false;
    _enqueueDbWrite(() => _db.signOut());
    notifyListeners();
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
    _refreshDebounce?.cancel();
    _lastDbError = null;
    _lastAuthError = null;
    _users.clear();
    _reports.clear();
    _notifications.clear();
    _buildings.clear();
    _categories.clear();
    // Data di memori dibersihkan segera; login berikutnya memuat ulang dari server.
    _enqueueDbWrite(() async {
      await _db.unsubscribe();
      await _db.signOut();
    });
    notifyListeners();
  }

  /// False jika password lama salah, password baru sama dengan lama, atau server gagal (lihat [lastDbError]).
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) return false;
    final cleanOld = oldPassword.trim();
    final cleanNew = newPassword.trim();
    if (cleanNew == cleanOld) {
      _lastDbError = 'Password baru harus berbeda dari password saat ini.';
      notifyListeners();
      return false;
    }
    if (cleanNew.length < minPasswordLength) {
      _lastDbError = 'Password baru minimal $minPasswordLength karakter.';
      notifyListeners();
      return false;
    }

    await _dbQueue;
    try {
      // Verifikasi password lama dengan login ulang ke akun yang sama.
      final loginKey = (user.email != null && user.email!.isNotEmpty)
          ? user.email!
          : user.username;
      final verifiedId = await _db.signIn(loginKey, cleanOld);
      if (verifiedId != user.id) return false;
      await _db.changeOwnPassword(cleanNew);
      _lastDbError = null;
      return true;
    } on AuthFailureException {
      return false;
    } on BackendException catch (e) {
      _lastDbError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Supabase change password error: $e');
      _lastDbError = 'Password gagal diganti karena server tidak bisa dihubungi.';
      notifyListeners();
      return false;
    }
  }

  /// Mahasiswa memperbarui nomor telepon & program studi miliknya sendiri.
  /// Mengembalikan null jika berhasil, atau pesan error jika gagal.
  Future<String?> updateOwnStudentProfile({
    required String phone,
    required String prodi,
  }) async {
    final user = _currentUser;
    if (user == null || !user.isMahasiswa) {
      return 'Hanya akun mahasiswa yang dapat mengubah data ini.';
    }
    final cleanPhone = phone.trim();
    final cleanProdi = prodi.trim();
    final digits = cleanPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9) {
      return 'Nomor telepon minimal 9 digit.';
    }
    if (cleanProdi.isEmpty) {
      return 'Program studi wajib dipilih.';
    }

    await _dbQueue;
    try {
      await _db.updateOwnStudentProfile(
        id: user.id,
        phone: cleanPhone,
        prodi: cleanProdi,
      );
      user.phone = cleanPhone;
      user.prodi = cleanProdi;
      _lastDbError = null;
      notifyListeners();
      return null;
    } on BackendException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Supabase update own profile error: $e');
      return 'Gagal menyimpan data diri. Periksa koneksi internet lalu coba lagi.';
    }
  }

  /// Mahasiswa menghapus akun miliknya sendiri secara permanen (verifikasi password).
  /// Mengembalikan null jika berhasil (dan langsung logout), atau pesan error jika gagal.
  Future<String?> deleteOwnStudentAccount(String password) async {
    final user = _currentUser;
    if (user == null || !user.isMahasiswa) {
      return 'Hanya akun mahasiswa yang dapat dihapus secara mandiri.';
    }
    final cleanPassword = password.trim();
    if (cleanPassword.isEmpty) {
      return 'Password saat ini wajib diisi untuk konfirmasi.';
    }

    await _dbQueue;
    try {
      await _db.deleteOwnStudentAccount(cleanPassword);
      logout();
      return null;
    } on BackendException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Supabase delete own account error: $e');
      return 'Gagal menghapus akun. Periksa koneksi internet lalu coba lagi.';
    }
  }

  // Data mahasiswa bersifat read-only bagi admin (mahasiswa mendaftar mandiri lewat Sign Up).
  Future<bool> addStudent({
    required String name,
    required String nim,
    required String prodi,
  }) async {
    return false;
  }

  Future<String?> _createAccount({
    required String username,
    required String password,
    required UserRole role,
    required String name,
    String? prodi,
  }) async {
    if (role != UserRole.teknisi) return null;
    await _dbQueue;
    try {
      return await _db.createAccount(
        username: username,
        password: password,
        role: role,
        name: name,
        prodi: prodi,
      );
    } catch (e) {
      debugPrint('Supabase create account error: $e');
      _lastDbError = e is BackendException
          ? e.message
          : 'Akun gagal dibuat karena server tidak bisa dihubungi.';
      notifyListeners();
      return null;
    }
  }

  bool updateStudent({
    required String id,
    required String name,
    required String prodi,
    String? newPassword,
  }) {
    // Admin hanya boleh melihat data mahasiswa, tidak boleh mengubahnya.
    return false;
  }

  Future<bool> addTechnician({
    required String name,
    required String employeeId,
    String specialty = '',
    String? initialPassword,
  }) async {
    if (!_isAdmin) return false;
    final cleanId = employeeId.trim().toLowerCase();
    final cleanName = name.trim();
    if (cleanId.length < 3 || cleanName.isEmpty) return false;
    final exists = _users.any(
      (u) =>
          u.username.toLowerCase() == cleanId ||
          (u.nim != null && u.nim!.toLowerCase() == cleanId),
    );
    if (exists) return false;

    final rawPass = (initialPassword != null && initialPassword.trim().length >= minPasswordLength)
        ? initialPassword.trim()
        : (cleanId.length >= minPasswordLength ? cleanId : '');
    if (rawPass.length < minPasswordLength) return false;
    final cleanSpecialty = specialty.trim().isEmpty ? null : specialty.trim();
    final id = await _createAccount(
      username: cleanId,
      password: rawPass,
      role: UserRole.teknisi,
      name: cleanName,
      prodi: cleanSpecialty,
    );
    if (id == null) return false;

    _users.add(AppUser(
      id: id,
      username: cleanId,
      role: UserRole.teknisi,
      name: cleanName,
      prodi: cleanSpecialty,
    ));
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
    if (cleanPass != null && cleanPass.isNotEmpty && cleanPass.length < minPasswordLength) {
      return false;
    }

    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;
    tech.name = cleanName;
    if (specialty != null) {
      tech.prodi = specialty.trim().isEmpty ? null : specialty.trim();
    }
    _enqueueDbWrite(() => _db.updateProfile(tech));
    if (cleanPass != null && cleanPass.isNotEmpty) {
      _enqueueDbWrite(() => _db.setAccountPassword(tech.id, cleanPass));
    }
    notifyListeners();
    return true;
  }

  bool setStudentPassword(String id, String newPassword) => false;

  bool setAccountPassword(String id, String newPassword) {
    if (!_isAdmin) return false;
    final target = _users.where((u) => u.id == id && u.isTeknisi).firstOrNull;
    if (target == null) return false;
    final cleanPass = newPassword.trim();
    if (cleanPass.length < minPasswordLength) return false;
    _enqueueDbWrite(() => _db.setAccountPassword(id, cleanPass));
    notifyListeners();
    return true;
  }

  bool resetStudentPassword(String id) => false;

  bool resetAccountPassword(String id) {
    if (!_isAdmin) return false;
    final target = _users.where((u) => u.id == id && u.isTeknisi).firstOrNull;
    if (target == null) return false;
    final defaultPass = target.username.trim();
    if (defaultPass.length < minPasswordLength) {
      _lastDbError =
          'Username teknisi kurang dari $minPasswordLength karakter. Gunakan menu Ganti Password untuk menentukan password baru.';
      notifyListeners();
      return false;
    }
    _enqueueDbWrite(() => _db.setAccountPassword(id, defaultPass));
    notifyListeners();
    return true;
  }

  void deleteStudent(String id) {}

  void deleteAccount(String id) {
    if (!_isAdmin) return;
    final target = _users.where((u) => u.id == id && u.isTeknisi).firstOrNull;
    if (target == null || target.id == _currentUser?.id) return;
    _users.removeWhere((u) => u.id == id);
    _enqueueDbWrite(() => _db.deleteAccount(id));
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

  /// Upload foto lalu simpan laporan. Melempar error jika server tidak bisa dihubungi,
  /// supaya formulir tidak dikosongkan sebelum laporan benar-benar tersimpan.
  Future<FacilityReport> createReport({
    required String categoryId,
    required String categoryName,
    required String building,
    required String room, // Deskripsi bebas ruangan / area
    required String title,
    required String description,
    List<String> photos = const [],
  }) async {
    final user = _currentUser;
    if (user == null) {
      throw StateError('Pengguna harus login untuk membuat laporan.');
    }

    final now = DateTime.now();
    final reporterName = user.name;
    final reporterNim = user.nim ?? user.username;

    await _dbQueue;
    final uploadedPhotos = await Future.wait(
      photos.map((path) => _isLocalPhoto(path) ? _db.uploadPhoto(path) : Future.value(path)),
    );

    final newReport = await _db.insertReport(FacilityReport(
      id: _nextId('rep'),
      code: '',
      reporterName: reporterName,
      reporterNim: reporterNim,
      categoryId: categoryId,
      categoryName: categoryName,
      building: building,
      room: room,
      title: title,
      description: description,
      photos: uploadedPhotos,
      createdAt: now,
      updatedAt: now,
      timeline: [],
    ));
    final code = newReport.code;

    final firstEntry = ReportTimelineEntry(
      status: ReportStatus.dilaporkan,
      actor: '$reporterName ($reporterNim)',
      role: 'Mahasiswa Pelapor',
      note: 'Laporan kerusakan fasilitas berhasil dikirim ke unit sarpras.',
      timestamp: now,
    );
    newReport.timeline.add(firstEntry);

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
    _enqueueDbWrite(
      () => _db.appendReportEvents(
        reportId: newReport.id,
        timeline: [firstEntry],
        notifications: [adminNotif],
      ),
    );

    notifyListeners();
    return newReport;
  }

  /// Menyimpan perubahan alur laporan. Foto bukti lokal di-upload dulu, lalu
  /// path lokalnya diganti URL Storage di laporan dan linimasa.
  void _persistReportChange(
    FacilityReport report, {
    ReportTimelineEntry? entry,
    List<InAppNotification> notifications = const [],
  }) {
    final asStaff = _isAdmin || _isTeknisi;
    _enqueueDbWrite(() async {
      var savedEntry = entry;
      final localProof = entry?.proofPhotoUrl;
      if (entry != null && localProof != null && _isLocalPhoto(localProof)) {
        final url = await _db.uploadPhoto(localProof);
        final photoIdx = report.proofPhotos.indexOf(localProof);
        if (photoIdx != -1) report.proofPhotos[photoIdx] = url;
        savedEntry = ReportTimelineEntry(
          status: entry.status,
          actor: entry.actor,
          role: entry.role,
          note: entry.note,
          timestamp: entry.timestamp,
          proofPhotoUrl: url,
        );
        final entryIdx = report.timeline.indexOf(entry);
        if (entryIdx != -1) report.timeline[entryIdx] = savedEntry;
      }
      await _db.updateReport(report, asStaff: asStaff);
      await _db.appendReportEvents(
        reportId: report.id,
        timeline: [?savedEntry],
        notifications: notifications,
      );
    });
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

    _enqueueDbWrite(() async {
      if (await _db.supportReport(report.id)) {
        await _db.appendReportEvents(reportId: report.id, notifications: [notif]);
      }
    });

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

    _persistReportChange(report, entry: timelineEntry, notifications: createdNotifs);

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

    _persistReportChange(report, entry: timelineEntry, notifications: createdNotifs);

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
    if (report.status != ReportStatus.selesai || report.isStudentConfirmed) return false;
    final cleanComment = comment.trim();
    if (rating < 1 || rating > 5 || cleanComment.isEmpty) return false;
    final now = DateTime.now();

    report.status = ReportStatus.selesai;
    report.isStudentConfirmed = true;
    report.resolvedAt = now;
    report.updatedAt = now;
    report.rating = rating;
    report.ratingComment = cleanComment;

    final studentName = _currentUser!.name;

    final timelineEntry = ReportTimelineEntry(
      status: ReportStatus.selesai,
      actor: studentName,
      role: 'Mahasiswa Pelapor',
      note: 'Dikonfirmasi selesai oleh mahasiswa dengan rating $rating bintang: "$cleanComment"',
      timestamp: now,
    );
    report.timeline.add(timelineEntry);

    final notif = InAppNotification(
      id: _nextId('notif_rate'),
      reportCode: report.code,
      title: 'Laporan ${report.code} Ditutup Pelapor',
      message: '$studentName mengonfirmasi selesai ($rating/5 bintang): "$cleanComment"',
      timestamp: now,
      recipientScope: 'admin',
      isPopupShown: false,
    );
    _notifications.insert(0, notif);

    _persistReportChange(report, entry: timelineEntry, notifications: [notif]);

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
    final cleanComment = comment.trim();
    if (rating < 1 || rating > 5 || cleanComment.isEmpty) return false;
    final now = DateTime.now();

    report.rating = rating;
    report.ratingComment = cleanComment;
    report.updatedAt = now;

    final studentName = _currentUser!.name;

    final timelineEntry = ReportTimelineEntry(
      status: report.status,
      actor: studentName,
      role: 'Mahasiswa Pelapor',
      note: 'Ulasan kepuasan fasilitas ($rating bintang): "$cleanComment"',
      timestamp: now,
    );
    report.timeline.add(timelineEntry);

    final notif = InAppNotification(
      id: _nextId('notif_rate'),
      reportCode: report.code,
      title: 'Ulasan Baru ${report.code}',
      message: '$studentName memberi $rating/5 bintang: "$cleanComment"',
      timestamp: now,
      recipientScope: 'admin',
      isPopupShown: false,
    );
    _notifications.insert(0, notif);

    _persistReportChange(report, entry: timelineEntry, notifications: [notif]);

    notifyListeners();
    return true;
  }

  bool reopenReportByStudent({
    required String reportId,
    required String reason,
  }) {
    final report = _reports.where((r) => r.id == reportId).firstOrNull;
    if (report == null || !isReportOwner(report)) return false;
    if (report.status != ReportStatus.selesai || report.isStudentConfirmed) return false;
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) return false;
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
      note: 'Laporan dibuka kembali oleh pelapor (Reopen). Alasan: $cleanReason',
      timestamp: now,
    );
    report.timeline.add(timelineEntry);

    final newNotifs = [
      InAppNotification(
        id: _nextId('notif_reopen'),
        reportCode: report.code,
        title: 'Laporan ${report.code} Dibuka Kembali',
        message: '$studentName mengajukan reopen: $cleanReason',
        timestamp: now,
        recipientScope: 'admin',
        isPopupShown: false,
      ),
      InAppNotification(
        id: _nextId('notif_reopen_tech'),
        reportCode: report.code,
        title: 'Reopen Tugas ${report.code}',
        message: '$studentName mengajukan perbaikan ulang: $cleanReason',
        timestamp: now,
        recipientScope: 'teknisi',
        isPopupShown: false,
      ),
    ];
    for (final notif in newNotifs.reversed) {
      _notifications.insert(0, notif);
    }

    _persistReportChange(report, entry: timelineEntry, notifications: newNotifs);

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
      _persistReportChange(report, entry: timelineEntry);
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
