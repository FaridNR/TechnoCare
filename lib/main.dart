import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/facility_models.dart';
import 'screens/admin_students_screen.dart';
import 'screens/admin_views.dart';
import 'screens/create_report_dialog.dart';
import 'screens/login_screen.dart';
import 'screens/notification_dialog.dart';
import 'screens/profile_screen.dart';
import 'screens/student_views.dart';
import 'screens/technician_views.dart';
import 'state/facility_repository.dart';
import 'theme/app_theme.dart';
import 'widgets/splash_screen.dart';

// Diisi lewat: flutter run --dart-define-from-file=supabase.config.json
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY belum diisi. '
      'Salin supabase.config.example.json ke supabase.config.json, isi nilainya, '
      'lalu jalankan: flutter run --dart-define-from-file=supabase.config.json',
    );
  }
  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
  runApp(const TechnoCareApp());
}

class TechnoCareApp extends StatelessWidget {
  /// Untuk test: repository dengan backend palsu. Kosong berarti pakai Supabase.
  final FacilityRepository? repository;

  const TechnoCareApp({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monitoring Fasilitas Kampus UM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: MainAuthGate(repository: repository),
    );
  }
}

class MainAuthGate extends StatefulWidget {
  final FacilityRepository? repository;

  const MainAuthGate({super.key, this.repository});

  @override
  State<MainAuthGate> createState() => _MainAuthGateState();
}

class _MainAuthGateState extends State<MainAuthGate> {
  late final FacilityRepository _repository = widget.repository ?? FacilityRepository();
  bool _lastLoggedIn = false;
  bool _lastRecoveryPending = false;

  @override
  void initState() {
    super.initState();
    _lastLoggedIn = _repository.isLoggedIn;
    _lastRecoveryPending = _repository.isPasswordRecoveryPending;
    _repository.addListener(_onAuthStateChanged);
    _repository.initPreferences();
  }

  void _onAuthStateChanged() {
    final loggedIn = _repository.isLoggedIn;
    final recoveryPending = _repository.isPasswordRecoveryPending;
    final lostSession = _lastLoggedIn && !loggedIn;
    final enteredRecovery = !_lastRecoveryPending && recoveryPending;
    _lastLoggedIn = loggedIn;
    _lastRecoveryPending = recoveryPending;

    if ((lostSession || enteredRecovery) && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    _repository.removeListener(_onAuthStateChanged);
    _repository.closeDatabase();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SplashScreen(
      child: ListenableBuilder(
        listenable: _repository,
        builder: (context, _) {
          if (_repository.isPasswordRecoveryPending) {
            return ResetPasswordScreen(repository: _repository);
          }
          if (!_repository.isLoggedIn) {
            return LoginScreen(repository: _repository);
          }
          return MainPortalScreen(
            key: ValueKey(_repository.currentUser?.id),
            repository: _repository,
          );
        },
      ),
    );
  }
}

class MainPortalScreen extends StatefulWidget {
  final FacilityRepository repository;

  const MainPortalScreen({super.key, required this.repository});

  @override
  State<MainPortalScreen> createState() => _MainPortalScreenState();
}

class _MainPortalScreenState extends State<MainPortalScreen> {
  int _currentStudentIndex = 0;
  int _studentReportsSubTab = 0;
  int _studentReportsSubTabVersion = 0;
  int _currentAdminIndex = 0;
  int _currentTechIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final user = widget.repository.currentUser;
        final isStudent = user?.isMahasiswa ?? true;
        final isTeknisi = user?.isTeknisi ?? false;
        final isCompact = MediaQuery.sizeOf(context).width < 360;
        final unclaimedTechCount = widget.repository.reports
            .where((r) =>
                r.status == ReportStatus.diproses &&
                (r.assignedTechnician == null || r.assignedTechnician!.trim().isEmpty))
            .length;

        return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: isStudent,
      appBar: AppBar(
        toolbarHeight: 52,
        titleSpacing: isCompact ? 10 : 16,
        backgroundColor: AppTheme.surface,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: isCompact ? 32 : 38,
              height: isCompact ? 32 : 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.border, width: 1.5),
                boxShadow: AppTheme.cardShadow,
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo_mulia.png',
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, err, stack) => const Icon(Icons.school, size: 20, color: AppTheme.primary),
                ),
              ),
            ),
            SizedBox(width: isCompact ? 8 : 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'TechnoCare',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    'Halo, ${user?.name ?? "Mahasiswa"}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Badge Role Pengguna
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: EdgeInsets.symmetric(horizontal: isCompact ? 7 : 10, vertical: 4),
            decoration: BoxDecoration(
              color: isStudent ? AppTheme.primaryContainer : AppTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              border: Border.all(
                color: isStudent ? AppTheme.mintAccent : AppTheme.border,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isStudent
                      ? Icons.school_rounded
                      : (isTeknisi ? Icons.engineering_rounded : Icons.admin_panel_settings_rounded),
                  size: 13,
                  color: AppTheme.primaryDark,
                ),
                const SizedBox(width: 4),
                Text(
                  isStudent
                      ? (isCompact ? 'Mhs' : 'Mahasiswa')
                      : (isTeknisi
                          ? (isCompact ? 'Teknisi' : 'Teknisi Sarpras')
                          : (isCompact ? 'Admin' : 'Admin Sarpras')),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryDark,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: isCompact ? 0 : 4),

          // Tombol Notifikasi In-App dengan Badge Merah
          Padding(
            padding: EdgeInsets.only(right: isCompact ? 4 : 12),
            child: IconButton(
              tooltip: 'Notifikasi',
              icon: Badge(
                isLabelVisible: widget.repository.unreadNotificationCount > 0,
                label: Text('${widget.repository.unreadNotificationCount}'),
                backgroundColor: AppTheme.urgentRed,
                child: const Icon(Icons.notifications_outlined, color: AppTheme.textPrimary),
              ),
              onPressed: () => NotificationSheet.show(context, widget.repository),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.repository.hasGlobalDbError)
            Material(
              key: const Key('global_db_error_banner'),
              color: AppTheme.urgentContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: AppTheme.urgentRed,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.repository.lastDbError!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF991B1B),
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () {
                        widget.repository.clearDbError();
                        widget.repository.refresh();
                      },
                      child: const Text(
                        'Muat Ulang',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup pesan error',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(0xFF991B1B),
                      ),
                      onPressed: widget.repository.clearDbError,
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: isStudent
                ? IndexedStack(
                    index: _currentStudentIndex,
                    children: [
                      StudentHomeScreen(
                        repository: widget.repository,
                        onNavigateToTab: (idx) => setState(() {
                          _currentStudentIndex = idx;
                          if (idx == 1) {
                            _studentReportsSubTab = 0;
                            _studentReportsSubTabVersion++;
                          }
                        }),
                        onOpenCampusTransparency: () => setState(() {
                          _currentStudentIndex = 1;
                          _studentReportsSubTab = 1;
                          _studentReportsSubTabVersion++;
                        }),
                      ),
                      TickerMode(
                        enabled: _currentStudentIndex == 1,
                        child: StudentReportsListScreen(
                          repository: widget.repository,
                          preferredSubTab: _studentReportsSubTab,
                          subTabVersion: _studentReportsSubTabVersion,
                        ),
                      ),
                      const SizedBox.shrink(),
                      const StudentGuideScreen(),
                      ProfileScreen(repository: widget.repository),
                    ],
                  )
                : (isTeknisi
                    ? IndexedStack(
                        index: _currentTechIndex,
                        children: [
                          TechnicianDashboardScreen(repository: widget.repository),
                          AdminStatsScreen(
                            repository: widget.repository,
                            isTechnicianScope: true,
                          ),
                          ProfileScreen(repository: widget.repository),
                        ],
                      )
                    : IndexedStack(
                        index: _currentAdminIndex,
                        children: [
                          AdminDashboardScreen(repository: widget.repository),
                          AdminStudentsScreen(repository: widget.repository),
                          AdminStatsScreen(repository: widget.repository),
                          AdminMasterDataScreen(repository: widget.repository),
                          ProfileScreen(repository: widget.repository),
                        ],
                      )),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: isStudent
            ? _buildStudentNotchedDock(context)
            : Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: AppTheme.border, width: 1.2),
                  boxShadow: AppTheme.floatingDockShadow,
                ),
                child: Row(
                  children: isTeknisi
                      ? [
                          _buildDockItem(
                            index: 0,
                            selectedIndex: _currentTechIndex,
                            icon: Icons.handyman_rounded,
                            label: 'Laporan',
                            badgeCount: unclaimedTechCount,
                            onTap: () => setState(() => _currentTechIndex = 0),
                          ),
                          _buildDockItem(
                            index: 1,
                            selectedIndex: _currentTechIndex,
                            icon: Icons.insights_rounded,
                            label: 'Statistik',
                            onTap: () => setState(() => _currentTechIndex = 1),
                          ),
                          _buildDockItem(
                            index: 2,
                            selectedIndex: _currentTechIndex,
                            icon: Icons.account_circle_rounded,
                            label: 'Akun',
                            onTap: () => setState(() => _currentTechIndex = 2),
                          ),
                        ]
                      : [
                          _buildDockItem(
                            index: 0,
                            selectedIndex: _currentAdminIndex,
                            icon: Icons.inbox_rounded,
                            label: 'Antrian',
                            badgeCount: widget.repository.reports
                                .where((r) => r.status == ReportStatus.dilaporkan)
                                .length,
                            onTap: () => setState(() => _currentAdminIndex = 0),
                          ),
                          _buildDockItem(
                            index: 1,
                            selectedIndex: _currentAdminIndex,
                            icon: Icons.people_alt_rounded,
                            label: 'Akun',
                            onTap: () => setState(() => _currentAdminIndex = 1),
                          ),
                          _buildDockItem(
                            index: 2,
                            selectedIndex: _currentAdminIndex,
                            icon: Icons.insights_rounded,
                            label: 'Statistik',
                            onTap: () => setState(() => _currentAdminIndex = 2),
                          ),
                          _buildDockItem(
                            index: 3,
                            selectedIndex: _currentAdminIndex,
                            icon: Icons.domain_rounded,
                            label: 'Gedung',
                            onTap: () => setState(() => _currentAdminIndex = 3),
                          ),
                          _buildDockItem(
                            index: 4,
                            selectedIndex: _currentAdminIndex,
                            icon: Icons.account_circle_rounded,
                            label: 'Profil',
                            onTap: () => setState(() => _currentAdminIndex = 4),
                          ),
                        ],
                ),
              ),
      ),
    );
      },
    );
  }

  Widget _buildStudentNotchedDock(BuildContext context) {
    const double barHeight = 64.0;
    const double fabSize = 58.0;
    const double fabRise = 20.0;
    const double notchGap = 7.0;
    const double stackHeight = barHeight + fabRise;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: SizedBox(
        height: stackHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Latar putih melengkung mengikuti kontur lingkaran tombol +
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: barHeight,
              child: CustomPaint(
                painter: _NotchedDockPainter(
                  fabRadius: fabSize / 2,
                  fabCenterOffsetY: (fabSize / 2) - fabRise,
                  notchGap: notchGap,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildDockItem(
                        index: 0,
                        selectedIndex: _currentStudentIndex,
                        icon: Icons.home_rounded,
                        label: 'Beranda',
                        onTap: () => setState(() => _currentStudentIndex = 0),
                      ),
                      _buildDockItem(
                        index: 1,
                        selectedIndex: _currentStudentIndex,
                        icon: Icons.assignment_rounded,
                        label: 'Laporan',
                        onTap: () => setState(() => _currentStudentIndex = 1),
                      ),
                      const SizedBox(width: 76),
                      _buildDockItem(
                        index: 3,
                        selectedIndex: _currentStudentIndex,
                        icon: Icons.menu_book_rounded,
                        label: 'Panduan',
                        onTap: () => setState(() => _currentStudentIndex = 3),
                      ),
                      _buildDockItem(
                        index: 4,
                        selectedIndex: _currentStudentIndex,
                        icon: Icons.person_rounded,
                        label: 'Profil',
                        onTap: () => setState(() => _currentStudentIndex = 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Tombol + tengah yang lebih besar dan terangkat di dalam lekukan putih
            Positioned(
              top: 0,
              child: Semantics(
                label: 'Buat laporan kerusakan',
                button: true,
                child: Container(
                  width: fabSize,
                  height: fabSize,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryDark.withValues(alpha: 0.34),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                        spreadRadius: -1,
                      ),
                    ],
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      splashColor: Colors.white.withValues(alpha: 0.26),
                      highlightColor: Colors.white.withValues(alpha: 0.12),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CreateReportScreen(repository: widget.repository),
                          ),
                        );
                      },
                      child: const Center(
                        child: Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 31,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDockItem({
    required int index,
    required int selectedIndex,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    int? badgeCount,
  }) {
    final isSelected = index == selectedIndex;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryContainer : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      icon,
                      size: 21,
                      color: isSelected ? AppTheme.primaryDark : AppTheme.textSecondary,
                    ),
                  ),
                  if (badgeCount != null && badgeCount > 0)
                    Positioned(
                      top: -2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppTheme.urgentRed,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? AppTheme.primaryDark : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Menggambar dock navigasi putih berbentuk pil dengan lekukan cekung halus
/// di tengah atas yang mengikuti kontur lingkaran tombol +.
class _NotchedDockPainter extends CustomPainter {
  final double fabRadius;
  final double fabCenterOffsetY;
  final double notchGap;

  const _NotchedDockPainter({
    required this.fabRadius,
    required this.fabCenterOffsetY,
    required this.notchGap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = h / 2;
    final cx = w / 2;
    final cy = fabCenterOffsetY;
    final notchR = fabRadius + notchGap;
    const shoulderR = 12.0;

    final dy = shoulderR - cy;
    final sumR = notchR + shoulderR;
    final dx = math.sqrt(math.max(0.0, sumR * sumR - dy * dy));
    final alpha = math.atan2(cy - shoulderR, dx);

    final path = Path()
      ..moveTo(r, 0)
      ..lineTo(cx - dx, 0)
      ..arcTo(
        Rect.fromCircle(center: Offset(cx - dx, shoulderR), radius: shoulderR),
        -math.pi / 2,
        (math.pi / 2) + alpha,
        false,
      )
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy), radius: notchR),
        math.pi + alpha,
        -(math.pi + 2 * alpha),
        false,
      )
      ..arcTo(
        Rect.fromCircle(center: Offset(cx + dx, shoulderR), radius: shoulderR),
        math.pi - alpha,
        (math.pi / 2) + alpha,
        false,
      )
      ..lineTo(w - r, 0)
      ..arcTo(
        Rect.fromCircle(center: Offset(w - r, r), radius: r),
        -math.pi / 2,
        math.pi,
        false,
      )
      ..lineTo(r, h)
      ..arcTo(
        Rect.fromCircle(center: Offset(r, r), radius: r),
        math.pi / 2,
        math.pi,
        false,
      )
      ..close();

    // Bayangan lembut mengambang di bawah seluruh bentuk dock melengkung
    final shadowPaint = Paint()
      ..color = const Color(0xFF0A2E17).withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.save();
    canvas.translate(0, 6);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    // Isi putih bersih + garis tepi tipis mengikuti lekukan
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppTheme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _NotchedDockPainter oldDelegate) =>
      oldDelegate.fabRadius != fabRadius ||
      oldDelegate.fabCenterOffsetY != fabCenterOffsetY ||
      oldDelegate.notchGap != notchGap;
}
