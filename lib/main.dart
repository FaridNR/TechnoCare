import 'package:flutter/material.dart';
import 'screens/admin_students_screen.dart';
import 'screens/admin_views.dart';
import 'screens/create_report_dialog.dart';
import 'screens/login_screen.dart';
import 'screens/notification_dialog.dart';
import 'screens/profile_screen.dart';
import 'screens/student_views.dart';
import 'state/facility_repository.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CampusCareApp());
}

class CampusCareApp extends StatelessWidget {
  const CampusCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monitoring Fasilitas Kampus UM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainAuthGate(),
    );
  }
}

class MainAuthGate extends StatefulWidget {
  const MainAuthGate({super.key});

  @override
  State<MainAuthGate> createState() => _MainAuthGateState();
}

class _MainAuthGateState extends State<MainAuthGate> {
  final FacilityRepository _repository = FacilityRepository();

  @override
  void initState() {
    super.initState();
    _repository.initPreferences();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repository,
      builder: (context, _) {
        if (!_repository.isLoggedIn) {
          return LoginScreen(repository: _repository);
        }
        return MainPortalScreen(repository: _repository);
      },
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
  int _currentAdminIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.repository.currentUser;
    final isStudent = user?.isMahasiswa ?? true;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.border, width: 1),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo_mulia.png',
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, err, stack) => const Icon(Icons.apartment, size: 20, color: AppTheme.primary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CampusCare',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Universitas Mulia Balikpapan',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary.withValues(alpha: 0.9),
                      fontWeight: FontWeight.normal,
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
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isStudent ? AppTheme.primaryContainer : AppTheme.secondary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isStudent ? Icons.school : Icons.admin_panel_settings,
                  size: 13,
                  color: isStudent ? AppTheme.primary : AppTheme.secondary,
                ),
                const SizedBox(width: 4),
                Text(
                  isStudent ? 'Mahasiswa' : 'Admin Sarpras',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isStudent ? AppTheme.primary : AppTheme.secondary,
                  ),
                ),
              ],
            ),
          ),

          // Tombol Notifikasi In-App dengan Badge Merah
          IconButton(
            icon: Badge(
              isLabelVisible: widget.repository.unreadNotificationCount > 0,
              label: Text('${widget.repository.unreadNotificationCount}'),
              backgroundColor: AppTheme.urgentRed,
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => NotificationSheet.show(context, widget.repository),
          ),
        ],
      ),
      body: isStudent
          ? IndexedStack(
              index: _currentStudentIndex,
              children: [
                StudentHomeScreen(
                  repository: widget.repository,
                  onNavigateToTab: (idx) => setState(() => _currentStudentIndex = idx),
                ),
                StudentReportsListScreen(repository: widget.repository),
                CreateReportScreen(repository: widget.repository),
                const StudentGuideScreen(),
                ProfileScreen(repository: widget.repository),
              ],
            )
          : IndexedStack(
              index: _currentAdminIndex,
              children: [
                AdminDashboardScreen(repository: widget.repository),
                AdminStudentsScreen(repository: widget.repository),
                AdminStatsScreen(repository: widget.repository),
                const AdminMasterDataScreen(),
                ProfileScreen(repository: widget.repository),
              ],
            ),
      bottomNavigationBar: isStudent
          ? NavigationBar(
              selectedIndex: _currentStudentIndex,
              onDestinationSelected: (idx) => setState(() => _currentStudentIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home, color: AppTheme.primary),
                  label: 'Beranda',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment, color: AppTheme.primary),
                  label: 'Laporan',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  selectedIcon: Icon(Icons.add_circle, color: AppTheme.primary),
                  label: 'Lapor Baru',
                ),
                NavigationDestination(
                  icon: Icon(Icons.help_outline),
                  selectedIcon: Icon(Icons.help, color: AppTheme.primary),
                  label: 'Panduan',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person, color: AppTheme.primary),
                  label: 'Profil',
                ),
              ],
            )
          : NavigationBar(
              selectedIndex: _currentAdminIndex,
              onDestinationSelected: (idx) => setState(() => _currentAdminIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.view_list_outlined),
                  selectedIcon: Icon(Icons.view_list, color: AppTheme.secondary),
                  label: 'Antrian',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people, color: AppTheme.secondary),
                  label: 'Mahasiswa',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart, color: AppTheme.secondary),
                  label: 'Statistik',
                ),
                NavigationDestination(
                  icon: Icon(Icons.business_outlined),
                  selectedIcon: Icon(Icons.business, color: AppTheme.secondary),
                  label: 'Gedung',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person, color: AppTheme.secondary),
                  label: 'Profil',
                ),
              ],
            ),
    );
  }
}
