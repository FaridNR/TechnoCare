import 'package:flutter/material.dart';
import 'models/facility_models.dart';
import 'screens/admin_views.dart';
import 'screens/create_report_dialog.dart';
import 'screens/notification_dialog.dart';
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
      home: const MainPortalScreen(),
    );
  }
}

class MainPortalScreen extends StatefulWidget {
  const MainPortalScreen({super.key});

  @override
  State<MainPortalScreen> createState() => _MainPortalScreenState();
}

class _MainPortalScreenState extends State<MainPortalScreen> {
  final FacilityRepository _repository = FacilityRepository();
  int _currentStudentTabIndex = 0;
  int _currentAdminTabIndex = 0;

  void _showRoleSwitchSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ganti Peran Pengguna (Simulasi Role)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih peran untuk menguji alur kerja Mahasiswa atau Admin Sarpras.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),

              // Opsi Mahasiswa
              Card(
                color: _repository.currentRole == UserRole.mahasiswa
                    ? AppTheme.primaryContainer
                    : Colors.white,
                child: ListTile(
                  leading: const Icon(Icons.school, color: AppTheme.primary),
                  title: const Text('Mahasiswa (Pelapor Kerusakan)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text('${_repository.currentUserName} (${_repository.currentUserNim}) • IFB5J UM', style: const TextStyle(fontSize: 12)),
                  trailing: _repository.currentRole == UserRole.mahasiswa
                      ? const Icon(Icons.check_circle, color: AppTheme.primary)
                      : null,
                  onTap: () {
                    _repository.switchRole(UserRole.mahasiswa);
                    if (Navigator.canPop(sheetCtx)) Navigator.pop(sheetCtx);
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Opsi Admin Sarpras
              Card(
                color: _repository.currentRole == UserRole.adminSarpras
                    ? AppTheme.primaryContainer
                    : Colors.white,
                child: ListTile(
                  leading: const Icon(Icons.admin_panel_settings, color: AppTheme.secondary),
                  title: const Text('Admin Unit Fasilitas & Sarpras', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text('${_repository.adminName} • ${_repository.adminRoleTitle}', style: const TextStyle(fontSize: 12)),
                  trailing: _repository.currentRole == UserRole.adminSarpras
                      ? const Icon(Icons.check_circle, color: AppTheme.secondary)
                      : null,
                  onTap: () {
                    _repository.switchRole(UserRole.adminSarpras);
                    if (Navigator.canPop(sheetCtx)) Navigator.pop(sheetCtx);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repository,
      builder: (context, _) {
        final isStudent = _repository.currentRole == UserRole.mahasiswa;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.apartment, color: AppTheme.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Monitoring Fasilitas',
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
              // Tombol Switch Role (Mahasiswa / Admin)
              ActionChip(
                avatar: Icon(
                  isStudent ? Icons.school : Icons.admin_panel_settings,
                  size: 16,
                  color: isStudent ? AppTheme.primary : AppTheme.secondary,
                ),
                label: Text(
                  isStudent ? 'Mahasiswa' : 'Admin',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isStudent ? AppTheme.primary : AppTheme.secondary,
                  ),
                ),
                backgroundColor: AppTheme.background,
                onPressed: _showRoleSwitchSheet,
              ),

              // Tombol Notifikasi In-App dengan Badge
              IconButton(
                icon: Badge(
                  isLabelVisible: _repository.unreadNotificationCount > 0,
                  label: Text('${_repository.unreadNotificationCount}'),
                  backgroundColor: AppTheme.urgentRed,
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () => NotificationSheet.show(context, _repository),
              ),
            ],
          ),
          body: isStudent
              ? IndexedStack(
                  index: _currentStudentTabIndex,
                  children: [
                    StudentHomeScreen(
                      repository: _repository,
                      onNavigateToTab: (idx) => setState(() => _currentStudentTabIndex = idx),
                    ),
                    StudentReportsListScreen(repository: _repository),
                    CreateReportScreen(repository: _repository),
                    _buildCampusGuideTab(),
                  ],
                )
              : IndexedStack(
                  index: _currentAdminTabIndex,
                  children: [
                    AdminDashboardScreen(repository: _repository),
                    AdminStatsScreen(repository: _repository),
                    const AdminMasterDataScreen(),
                  ],
                ),
          bottomNavigationBar: isStudent
              ? NavigationBar(
                  selectedIndex: _currentStudentTabIndex,
                  onDestinationSelected: (idx) => setState(() => _currentStudentTabIndex = idx),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home, color: AppTheme.primary),
                      label: 'Beranda',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.assignment_outlined),
                      selectedIcon: Icon(Icons.assignment, color: AppTheme.primary),
                      label: 'Laporan Saya',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.add_circle_outline),
                      selectedIcon: Icon(Icons.add_circle, color: AppTheme.primary),
                      label: 'Lapor Baru',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.info_outline),
                      selectedIcon: Icon(Icons.info, color: AppTheme.primary),
                      label: 'Panduan',
                    ),
                  ],
                )
              : NavigationBar(
                  selectedIndex: _currentAdminTabIndex,
                  onDestinationSelected: (idx) => setState(() => _currentAdminTabIndex = idx),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.view_list_outlined),
                      selectedIcon: Icon(Icons.view_list, color: AppTheme.secondary),
                      label: 'Antrian Masuk',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.bar_chart_outlined),
                      selectedIcon: Icon(Icons.bar_chart, color: AppTheme.secondary),
                      label: 'Statistik SLA',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.business_outlined),
                      selectedIcon: Icon(Icons.business, color: AppTheme.secondary),
                      label: 'Master Data',
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildCampusGuideTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Alur Pelaporan Fasilitas Kampus',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildWorkflowStep(
                  step: '1',
                  title: 'Dilaporkan',
                  desc: 'Mahasiswa mengirim foto & lokasi kerusakan melalui form aplikasi.',
                  color: ReportStatus.dilaporkan.color,
                ),
                const Divider(height: 20, color: AppTheme.border),
                _buildWorkflowStep(
                  step: '2',
                  title: 'Diproses',
                  desc: 'Admin sarpras memverifikasi, menentukan prioritas, dan menugaskan teknisi.',
                  color: ReportStatus.diproses.color,
                ),
                const Divider(height: 20, color: AppTheme.border),
                _buildWorkflowStep(
                  step: '3',
                  title: 'Diperbaiki',
                  desc: 'Teknisi menyelesaikan perbaikan fisik di lapangan dan menyertakan foto bukti.',
                  color: ReportStatus.diperbaiki.color,
                ),
                const Divider(height: 20, color: AppTheme.border),
                _buildWorkflowStep(
                  step: '4',
                  title: 'Selesai',
                  desc: 'Mahasiswa mengonfirmasi hasil dan memberi rating kepuasan (1-5 bintang).',
                  color: ReportStatus.selesai.color,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          'Kontak Cepat Sarpras & Teknisi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: const Icon(Icons.phone_in_talk, color: AppTheme.primary),
            title: const Text('Posko Keamanan & Satpam UM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: const Text('Gerbang Utama Universitas Mulia • Siaga 24 Jam', style: TextStyle(fontSize: 12)),
            trailing: const Text('0542-760123', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.support_agent, color: AppTheme.primary),
            title: const Text('Layanan PTIK (Wi-Fi & Jaringan)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: const Text('Gedung Cheng Ho Lt. 1 • Jam Kerja 08.00 - 16.30', style: TextStyle(fontSize: 12)),
            trailing: const Text('Ext. 104', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkflowStep({
    required String step,
    required String title,
    required String desc,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Text(
            step,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
