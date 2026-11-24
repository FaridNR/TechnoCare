import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import 'create_report_dialog.dart';
import 'report_detail_screen.dart';

IconData getStudentCategoryIcon(String categoryId) {
  switch (categoryId) {
    case 'cat_ac':
      return Icons.ac_unit_rounded;
    case 'cat_net':
      return Icons.wifi_rounded;
    case 'cat_elec':
      return Icons.lightbulb_outline_rounded;
    case 'cat_proj':
      return Icons.videocam_outlined;
    case 'cat_furn':
      return Icons.chair_outlined;
    case 'cat_sani':
      return Icons.water_drop_outlined;
    case 'cat_bldg':
      return Icons.door_front_door_outlined;
    case 'cat_clean':
      return Icons.cleaning_services_outlined;
    default:
      return Icons.build_circle_outlined;
  }
}

Color getStudentCategoryColor(String categoryId) {
  switch (categoryId) {
    case 'cat_ac':
      return const Color(0xFF0284C7); // Sky blue
    case 'cat_net':
      return const Color(0xFF4F46E5); // Indigo
    case 'cat_elec':
      return const Color(0xFFD97706); // Amber
    case 'cat_proj':
      return const Color(0xFF7C3AED); // Violet
    case 'cat_furn':
      return const Color(0xFFB45309); // Warm Brown
    case 'cat_sani':
      return const Color(0xFF0D9488); // Teal
    case 'cat_bldg':
      return const Color(0xFF475569); // Slate
    case 'cat_clean':
      return const Color(0xFF059669); // Emerald
    default:
      return const Color(0xFF15803D);
  }
}

// ==========================================
// 1. BERANDA MAHASISWA (GEN Z SIMPEL & ENERGIK)
// ==========================================
class StudentHomeScreen extends StatelessWidget {
  final FacilityRepository repository;
  final ValueChanged<int> onNavigateToTab;

  const StudentHomeScreen({
    super.key,
    required this.repository,
    required this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final user = repository.currentUser;
        final reports = repository.reports;
        final myReports = reports.where((r) => r.reporterNim == (user?.nim ?? '')).toList();
        final needsConfirmation = myReports.where((r) => r.status == ReportStatus.diperbaiki).toList();
        final activeMyReports = myReports.where((r) => r.status != ReportStatus.selesai).length;

        final campusProcessing = reports.where((r) => r.status == ReportStatus.diproses).length;
        final campusRepaired = reports.where((r) => r.status == ReportStatus.diperbaiki).length;
        final campusFinished = reports.where((r) => r.status == ReportStatus.selesai).length;

        return CampusBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // 1. Hero Identity Card (Deep Forest Green, Clean & Personal)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF15803D), Color(0xFF0F4A25)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Avatar Initial Circle
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.18),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            (user?.name.isNotEmpty == true) ? user!.name[0] : 'M',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'Mahasiswa Universitas Mulia',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'NIM: ${user?.nim ?? "-"} • ${user?.prodi ?? "S1 Informatika"} (${user?.kelas ?? "-"})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Micro Status Strip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFFA7F3D0),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              activeMyReports > 0
                                  ? '$activeMyReports Laporan kamu sedang diproses'
                                  : 'Layanan Sarpras Aktif • White Campus',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              activeMyReports > 0 ? 'Dipantau' : 'Prima',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. Tombol Utama Lebar & Taktil: Laporkan Kerusakan
              SizedBox(
                height: 52,
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                    shadowColor: AppTheme.primary.withValues(alpha: 0.35),
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
                  label: const Text(
                    'Laporkan Kerusakan Fasilitas',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: -0.1),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateReportScreen(repository: repository),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // 3. Banner Konfirmasi Diperbaiki (Muncul jika ada laporan siap dinilai)
              if (needsConfirmation.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4), width: 1.2),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDE68A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.build_circle_rounded, color: Color(0xFFB45309), size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${needsConfirmation.length} Laporan Telah Selesai Diperbaiki',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${needsConfirmation.first.title} (${needsConfirmation.first.code}). Silakan konfirmasi hasil pekerjaan teknisi.',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Color(0xFF78350F), height: 1.3),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReportDetailScreen(
                                      reportId: needsConfirmation.first.id,
                                      repository: repository,
                                    ),
                                  ),
                                );
                              },
                              child: const Text(
                                'Cek & Nilai Sekarang →',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 4. Ringkasan Status Laporan Saya
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Laporan Saya',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateToTab(1),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryDark,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    ),
                    child: const Text(
                      'Lihat Semua →',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // 4 Kartu Status Ringkas
              Row(
                children: [
                  _buildStatTile(
                    label: 'Dilaporkan',
                    count: myReports.where((r) => r.status == ReportStatus.dilaporkan).length,
                    color: ReportStatus.dilaporkan.color,
                    bg: ReportStatus.dilaporkan.containerColor,
                    onTap: () => onNavigateToTab(1),
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Diproses',
                    count: myReports.where((r) => r.status == ReportStatus.diproses).length,
                    color: ReportStatus.diproses.color,
                    bg: ReportStatus.diproses.containerColor,
                    onTap: () => onNavigateToTab(1),
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Diperbaiki',
                    count: myReports.where((r) => r.status == ReportStatus.diperbaiki).length,
                    color: ReportStatus.diperbaiki.color,
                    bg: ReportStatus.diperbaiki.containerColor,
                    onTap: () => onNavigateToTab(1),
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Selesai',
                    count: myReports.where((r) => r.status == ReportStatus.selesai).length,
                    color: ReportStatus.selesai.color,
                    bg: ReportStatus.selesai.containerColor,
                    onTap: () => onNavigateToTab(1),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 5. Transparansi Fasilitas Kampus UM
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Transparansi Fasilitas Kampus UM',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateToTab(1),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryDark,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    ),
                    child: const Text(
                      'Buka Laporan →',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.border, width: 1.2),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.travel_explore, size: 16, color: Color(0xFF2563EB)),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Status Penanganan Seluruh Mahasiswa',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildStatTile(
                          label: 'Diproses',
                          count: campusProcessing,
                          color: ReportStatus.diproses.color,
                          bg: ReportStatus.diproses.containerColor,
                          onTap: () => onNavigateToTab(1),
                        ),
                        const SizedBox(width: 8),
                        _buildStatTile(
                          label: 'Diperbaiki',
                          count: campusRepaired,
                          color: ReportStatus.diperbaiki.color,
                          bg: ReportStatus.diperbaiki.containerColor,
                          onTap: () => onNavigateToTab(1),
                        ),
                        const SizedBox(width: 8),
                        _buildStatTile(
                          label: 'Selesai',
                          count: campusFinished,
                          color: ReportStatus.selesai.color,
                          bg: ReportStatus.selesai.containerColor,
                          onTap: () => onNavigateToTab(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryDark,
                          side: const BorderSide(color: AppTheme.primary, width: 1.3),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.travel_explore, size: 16),
                        label: const Text(
                          'Pantau Laporan Diproses, Diperbaiki & Selesai',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => onNavigateToTab(1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 6. Dua Akses Cepat Utama (Simpel & Fokus)
              Row(
                children: [
                  Expanded(
                    child: _buildQuickActionCard(
                      icon: Icons.assignment_outlined,
                      title: 'Laporan Saya',
                      desc: '${myReports.length} Laporan terdata',
                      color: AppTheme.primary,
                      bg: const Color(0xFFF0FDF4),
                      onTap: () => onNavigateToTab(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildQuickActionCard(
                      icon: Icons.menu_book_outlined,
                      title: 'Alur & Panduan',
                      desc: '4 Tahap penanganan',
                      color: const Color(0xFFD97706),
                      bg: const Color(0xFFFFFBEB),
                      onTap: () => onNavigateToTab(3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    },
  );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String desc,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border, width: 1.2),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile({
    required String label,
    required int count,
    required Color color,
    required Color bg,
    VoidCallback? onTap,
  }) {
    final tile = Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );

    return Expanded(
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: tile,
            )
          : tile,
    );
  }
}

// ==========================================
// 2. DAFTAR LAPORAN MAHASISWA & TRANSPARANSI KAMPUS (FR-03 & TRANSPARANSI)
// ==========================================
class StudentReportsListScreen extends StatefulWidget {
  final FacilityRepository repository;

  const StudentReportsListScreen({super.key, required this.repository});

  @override
  State<StudentReportsListScreen> createState() => _StudentReportsListScreenState();
}

class _StudentReportsListScreenState extends State<StudentReportsListScreen>
    with SingleTickerProviderStateMixin {
  int _selectedTab = 0; // 0: Laporan Saya, 1: Semua Mahasiswa (Diproses, Diperbaiki, Selesai)
  ReportStatus? _filterStatus;
  String? _filterBuilding;
  String _searchQuery = '';
  final _searchController = TextEditingController();
  bool _isFilterMenuOpen = false;
  bool _isSearchingFilter = false;
  late final AnimationController _filterAnimController;
  late final Animation<double> _filterExpandAnim;

  @override
  void initState() {
    super.initState();
    _filterAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _filterExpandAnim = CurvedAnimation(
      parent: _filterAnimController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _filterAnimController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final currentNim = widget.repository.currentUser?.nim ?? '';
        final allReports = widget.repository.reports;

        // Hitung jumlah laporan untuk badge tab
        final myReportsCount = allReports.where((r) => r.reporterNim == currentNim).length;
        final campusProcessedCount = allReports.where((r) {
          return r.status == ReportStatus.diproses ||
              r.status == ReportStatus.diperbaiki ||
              r.status == ReportStatus.selesai;
        }).length;

        // Filter data sesuai tab yang dipilih
        final displayedReports = allReports.where((r) {
          if (_selectedTab == 0) {
            // Tab 0: Laporan Saya
            if (r.reporterNim != currentNim) return false;
          } else {
            // Tab 1: Semua Mahasiswa (Diproses, Diperbaiki, Selesai)
            final isPublicStatus = r.status == ReportStatus.diproses ||
                r.status == ReportStatus.diperbaiki ||
                r.status == ReportStatus.selesai;
            if (!isPublicStatus) return false;
          }

          // Filter status
          if (_filterStatus != null && r.status != _filterStatus) {
            return false;
          }

          // Filter gedung
          if (_filterBuilding != null && r.building != _filterBuilding) {
            return false;
          }

          // Filter pencarian
          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            final matchCode = r.code.toLowerCase().contains(q);
            final matchTitle = r.title.toLowerCase().contains(q);
            final matchRoom = r.room.toLowerCase().contains(q);
            final matchBuilding = r.building.toLowerCase().contains(q);
            final matchReporter = r.reporterName.toLowerCase().contains(q);
            if (!matchCode && !matchTitle && !matchRoom && !matchBuilding && !matchReporter) {
              return false;
            }
          }

          return true;
        }).toList();

        // Status yang dapat difilter pada tab saat ini
        final availableStatusFilters = _selectedTab == 0
            ? ReportStatus.values
            : [ReportStatus.diproses, ReportStatus.diperbaiki, ReportStatus.selesai];

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: CampusBackground(
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Container(
                    color: AppTheme.surface,
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(
                      _selectedTab == 0 ? 'Laporan Saya' : 'Laporan Seluruh Mahasiswa',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              ];
            },
            body: Column(
              children: [
                // Sticky Header Bar Filter & Pencarian (Tetap Standby saat scroll)
                Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(bottom: BorderSide(color: AppTheme.border, width: 1)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Segmented Switch Tab: Laporan Saya vs Semua Mahasiswa
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() {
                                  _selectedTab = 0;
                                  _filterStatus = null;
                                  _filterBuilding = null;
                                }),
                                borderRadius: BorderRadius.circular(9),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: _selectedTab == 0 ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: _selectedTab == 0
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.06),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Laporan Saya ($myReportsCount)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: _selectedTab == 0 ? FontWeight.bold : FontWeight.w600,
                                      color: _selectedTab == 0 ? AppTheme.primary : AppTheme.textSecondary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() {
                                  _selectedTab = 1;
                                  _filterStatus = null;
                                  _filterBuilding = null;
                                }),
                                borderRadius: BorderRadius.circular(9),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: _selectedTab == 1 ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: _selectedTab == 1
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.06),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Semua Mahasiswa ($campusProcessedCount)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: _selectedTab == 1 ? FontWeight.bold : FontWeight.w600,
                                      color: _selectedTab == 1 ? AppTheme.primary : AppTheme.textSecondary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Tombol Bulat Berputar & Menu Filter Horizontal (Memanjang ke Kanan)
                      _buildFilterBar(availableStatusFilters),
                    ],
                  ),
                ),

                // Daftar Laporan
                Expanded(
                  child: RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: () async {
                      await Future.delayed(const Duration(milliseconds: 600));
                      if (mounted) setState(() {});
                    },
                    child: displayedReports.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: ClampingScrollPhysics(),
                            ),
                            children: [
                              SizedBox(
                                height: 320,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.inbox_outlined, size: 48, color: AppTheme.textSecondary.withValues(alpha: 0.5)),
                                        const SizedBox(height: 12),
                                        Text(
                                          _selectedTab == 0
                                              ? 'Tidak Ada Laporan Saya yang Cocok'
                                              : 'Tidak Ada Laporan Mahasiswa yang Cocok',
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Coba sesuaikan filter status, gedung, atau kata kunci pencarian.',
                                          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: ClampingScrollPhysics(),
                            ),
                            padding: const EdgeInsets.all(16),
                            itemCount: displayedReports.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, idx) {
                            final report = displayedReports[idx];
                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(color: AppTheme.border, width: 1.2),
                            ),
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReportDetailScreen(
                                      reportId: report.id,
                                      repository: widget.repository,
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        // Category Icon + Priority Tag
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: getStudentCategoryColor(report.categoryId).withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                getStudentCategoryIcon(report.categoryId),
                                                size: 13,
                                                color: getStudentCategoryColor(report.categoryId),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                report.priority.label,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: report.priority.color,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            report.code,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                              color: AppTheme.textPrimary,
                                              letterSpacing: 0.3,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: report.status.containerColor,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(color: report.status.color, shape: BoxShape.circle),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                report.status.label,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: report.status.color,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      report.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      report.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _buildMiniProgressStepper(report.status),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        const Icon(Icons.place_outlined, size: 13, color: AppTheme.textSecondary),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            report.locationString,
                                            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _formatDate(report.createdAt),
                                          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                        ),
                                      ],
                                    ),

                                    // Info Pelapor Mahasiswa jika pada Tab Semua Mahasiswa
                                    if (_selectedTab == 1) ...[
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(Icons.school_outlined, size: 13, color: AppTheme.primary),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Pelapor: ${report.reporterName} (${report.reporterNim})',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],

                                    // Teknisi yang ditugaskan jika ada
                                    if (report.assignedTechnician != null) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.handyman_outlined, size: 13, color: AppTheme.secondary),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Teknisi: ${report.assignedTechnician}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.secondary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],

                                    // Badge Foto Kerusakan dari Pelapor jika ada
                                    if (report.photos.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: AppTheme.border),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.image_outlined, size: 12, color: AppTheme.textSecondary),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                'Foto kendala terlampir (${report.photos.length})',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.textSecondary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    // Badge Foto Bukti Perbaikan jika ada
                                    if (report.proofPhotos.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryContainer,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.check_circle_outline, size: 12, color: AppTheme.primary),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                'Foto bukti penanganan terlampir',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppTheme.primary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    // Ulasan Rating jika sudah Selesai
                                    if (report.status == ReportStatus.selesai) ...[
                                      const SizedBox(height: 6),
                                      if (report.rating != null) ...[
                                        Row(
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: List.generate(
                                                5,
                                                (starIdx) => Icon(
                                                  starIdx < (report.rating ?? 0) ? Icons.star : Icons.star_border,
                                                  size: 14,
                                                  color: Colors.amber,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                'Rating: ${report.rating}/5${report.ratingComment != null && report.ratingComment!.isNotEmpty ? ' • \"${report.ratingComment}\"' : ''}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.textSecondary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ] else if (_selectedTab == 0) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: const Color(0xFF86EFAC)),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.star_outline_rounded, size: 14, color: Color(0xFF15803D)),
                                              SizedBox(width: 5),
                                              Text(
                                                'Beri rating & ulasan kepuasan di Detail Laporan',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF15803D),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],

                                    // Tombol Dukungan Saya Juga Mengalami pada Tab Semua Mahasiswa
                                    if (_selectedTab == 1 && report.status != ReportStatus.selesai) ...[
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: AppTheme.accent,
                                                side: const BorderSide(color: AppTheme.accent),
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                              icon: const Icon(Icons.thumb_up_alt_outlined, size: 14),
                                              label: Text(
                                                'Saya Juga Mengalami (${report.meTooCount})',
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              onPressed: () {
                                                widget.repository.supportExistingReport(report.id);
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text('Dukungan kamu untuk ${report.code} berhasil ditambahkan!'),
                                                    duration: const Duration(seconds: 2),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          TextButton(
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => ReportDetailScreen(
                                                    reportId: report.id,
                                                    repository: widget.repository,
                                                  ),
                                                ),
                                              );
                                            },
                                            child: const Text('Detail', style: TextStyle(fontSize: 12)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  },
);
  }

  Widget _buildMiniProgressStepper(ReportStatus status) {
    int activeIndex = 1;
    if (status == ReportStatus.dilaporkan) {
      activeIndex = 1;
    } else if (status == ReportStatus.diproses) {
      activeIndex = 2;
    } else if (status == ReportStatus.diperbaiki) {
      activeIndex = 3;
    } else if (status == ReportStatus.selesai) {
      activeIndex = 4;
    } else if (status == ReportStatus.ditolak) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'Ditolak Sarpras',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.urgentRed),
        ),
      );
    }

    const stepLabels = ['Dilaporkan', 'Diproses', 'Diperbaiki', 'Selesai'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(4, (i) {
            final isFilled = i < activeIndex;
            return Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                decoration: BoxDecoration(
                  color: isFilled ? AppTheme.primary : AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                'Tahap $activeIndex/4: ${stepLabels[activeIndex - 1]}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: status.color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              status == ReportStatus.selesai ? 'Tuntas' : '${(activeIndex / 4 * 100).toInt()}%',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterBar(List<ReportStatus> availableStatusFilters) {
    final hasActiveFilter = _filterStatus != null ||
        _filterBuilding != null ||
        _searchQuery.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Tombol bulat berputar pas di bawah 'Laporan Saya' (pojok kiri)
          _buildFilterCircleButton(hasActiveFilter),

          // 2. Menu yang memanjang horizontal ke kanan sampai bawah 'Semua Mahasiswa'
          // dengan animasi SizeTransition (expand & collapse kedua arah)
          Expanded(
            child: AnimatedBuilder(
              animation: _filterExpandAnim,
              builder: (context, child) {
                if (_filterAnimController.value == 0.0 && !_isFilterMenuOpen) {
                  return const SizedBox.shrink();
                }
                return child!;
              },
              child: SizeTransition(
                axis: Axis.horizontal,
                axisAlignment: -1.0, // Memanjang dari kiri ke kanan saat buka, menyusut ke kiri saat tutup
                sizeFactor: _filterExpandAnim,
                child: FadeTransition(
                  opacity: _filterExpandAnim,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _buildExpandedFilterMenu(
                      availableStatusFilters,
                      hasActiveFilter,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCircleButton(bool hasActiveFilter) {
    return Tooltip(
      message: _isFilterMenuOpen
          ? 'Tutup Filter & Pencarian'
          : 'Filter & Pencarian Laporan',
      child: InkWell(
        key: const Key('filter_circle_button'),
        onTap: () {
          setState(() {
            _isFilterMenuOpen = !_isFilterMenuOpen;
            if (_isFilterMenuOpen) {
              _filterAnimController.forward();
            } else {
              _isSearchingFilter = false;
              _filterAnimController.reverse();
            }
          });
        },
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _isFilterMenuOpen
                    ? AppTheme.primary
                    : (hasActiveFilter ? AppTheme.primaryContainer : Colors.white),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isFilterMenuOpen
                      ? AppTheme.primary
                      : (hasActiveFilter ? AppTheme.primary : AppTheme.border),
                  width: hasActiveFilter || _isFilterMenuOpen ? 1.5 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: RotationTransition(
                turns: Tween<double>(begin: 0.0, end: 0.5).animate(_filterExpandAnim),
                child: Icon(
                  _isFilterMenuOpen ? Icons.close_rounded : Icons.tune_rounded,
                  size: 20,
                  color: _isFilterMenuOpen
                      ? Colors.white
                      : (hasActiveFilter ? AppTheme.primary : AppTheme.textPrimary),
                ),
              ),
            ),
            // Indikator jika ada filter/search yang sedang aktif saat menu tertutup
            if (hasActiveFilter && !_isFilterMenuOpen)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedFilterMenu(
    List<ReportStatus> availableStatusFilters,
    bool hasActiveFilter,
  ) {
    return Container(
      key: const Key('filter_expanded_menu'),
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: _isSearchingFilter
            ? _buildInlineSearchField()
            : _buildFilterActionButtons(availableStatusFilters, hasActiveFilter),
      ),
    );
  }

  Widget _buildInlineSearchField() {
    return Row(
      children: [
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.arrow_back_rounded, size: 18, color: AppTheme.textSecondary),
          tooltip: 'Kembali ke Filter',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => setState(() => _isSearchingFilter = false),
        ),
        Expanded(
          child: TextField(
            controller: _searchController,
            autofocus: true,
            style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: _selectedTab == 0
                  ? 'Cari kode, judul, ruangan...'
                  : 'Cari kode, pelapor, gedung...',
              hintStyle: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary.withValues(alpha: 0.7),
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              isDense: true,
            ),
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
          ),
        ),
        if (_searchQuery.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.clear_rounded, size: 16, color: AppTheme.textSecondary),
            tooltip: 'Hapus Pencarian',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildFilterActionButtons(
    List<ReportStatus> availableStatusFilters,
    bool hasActiveFilter,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: Row(
        children: [
          // 1. Tombol Buka Input Pencarian
          InkWell(
            onTap: () => setState(() => _isSearchingFilter = true),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: _searchQuery.isNotEmpty
                    ? AppTheme.primaryContainer
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _searchQuery.isNotEmpty ? AppTheme.primary : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 14,
                    color: _searchQuery.isNotEmpty ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 3),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 70),
                    child: Text(
                      _searchQuery.isNotEmpty ? _searchQuery : 'Cari',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: _searchQuery.isNotEmpty ? FontWeight.bold : FontWeight.w600,
                        color: _searchQuery.isNotEmpty ? AppTheme.primary : AppTheme.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),

          // 2. Pill Filter Status
          _buildCompactStatusPill(availableStatusFilters),
          const SizedBox(width: 4),

          // 3. Pill Filter Gedung
          _buildCompactBuildingPill(),

          // 4. Tombol Reset jika ada filter aktif
          if (hasActiveFilter) ...[
            const SizedBox(width: 4),
            Tooltip(
              message: 'Reset Semua Filter',
              child: InkWell(
                onTap: () => setState(() {
                  _filterStatus = null;
                  _filterBuilding = null;
                  _searchQuery = '';
                  _searchController.clear();
                  _isSearchingFilter = false;
                }),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh_rounded, size: 13, color: Color(0xFFDC2626)),
                      SizedBox(width: 2),
                      Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompactStatusPill(List<ReportStatus> availableStatuses) {
    final hasFilter = _filterStatus != null;
    final activeColor = hasFilter ? _filterStatus!.color : AppTheme.textSecondary;
    final activeBg = hasFilter ? _filterStatus!.containerColor : const Color(0xFFF1F5F9);
    final activeBorder = hasFilter ? _filterStatus!.color : Colors.transparent;

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: const PopupMenuThemeData(
          surfaceTintColor: Colors.transparent,
        ),
      ),
      child: PopupMenuButton<ReportStatus?>(
        tooltip: 'Pilih Status',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTheme.border),
        ),
        color: Colors.white,
        onSelected: (st) => setState(() => _filterStatus = st),
        itemBuilder: (context) {
          return [
            PopupMenuItem<ReportStatus?>(
              value: null,
              child: Row(
                children: [
                  Icon(
                    _filterStatus == null ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: _filterStatus == null ? AppTheme.primary : AppTheme.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Semua Status',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _filterStatus == null ? FontWeight.bold : FontWeight.normal,
                        color: _filterStatus == null ? AppTheme.primary : AppTheme.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(height: 1),
            ...availableStatuses.map((st) {
              final isSelected = _filterStatus == st;
              return PopupMenuItem<ReportStatus?>(
                value: st,
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: isSelected ? st.color : AppTheme.textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: st.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        st.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? st.color : AppTheme.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ];
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: activeBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: activeBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasFilter ? _filterStatus!.icon : Icons.filter_list_rounded,
                size: 14,
                color: activeColor,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 80),
                child: Text(
                  _filterStatus?.label ?? 'Status',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: hasFilter ? FontWeight.bold : FontWeight.w600,
                    color: hasFilter ? _filterStatus!.color : AppTheme.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: activeColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactBuildingPill() {
    final hasFilter = _filterBuilding != null;
    final activeColor = hasFilter ? AppTheme.primary : AppTheme.textSecondary;
    final activeBg = hasFilter ? AppTheme.primaryContainer : const Color(0xFFF1F5F9);
    final activeBorder = hasFilter ? AppTheme.primary : Colors.transparent;

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: const PopupMenuThemeData(
          surfaceTintColor: Colors.transparent,
        ),
      ),
      child: PopupMenuButton<String?>(
        tooltip: 'Pilih Gedung',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTheme.border),
        ),
        color: Colors.white,
        onSelected: (bldg) => setState(() => _filterBuilding = bldg),
        itemBuilder: (context) {
          return [
            PopupMenuItem<String?>(
              value: null,
              child: Row(
                children: [
                  Icon(
                    _filterBuilding == null ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: _filterBuilding == null ? AppTheme.primary : AppTheme.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Semua Gedung',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _filterBuilding == null ? FontWeight.bold : FontWeight.normal,
                        color: _filterBuilding == null ? AppTheme.primary : AppTheme.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(height: 1),
            ...widget.repository.buildings.map((bldg) {
              final isSelected = _filterBuilding == bldg;
              return PopupMenuItem<String?>(
                value: bldg,
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: isSelected ? AppTheme.primary : AppTheme.textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.business_outlined, size: 16, color: AppTheme.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        bldg,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ];
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: activeBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: activeBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.apartment_rounded,
                size: 14,
                color: activeColor,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 80),
                child: Text(
                  _filterBuilding ?? 'Gedung',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: hasFilter ? FontWeight.bold : FontWeight.w600,
                    color: hasFilter ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: activeColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

// ==========================================
// 3. TAB PANDUAN PELAPORAN
// (Kontak cepat sarpras & teknisi telah dihapus sesuai instruksi)
// ==========================================
class StudentGuideScreen extends StatelessWidget {
  const StudentGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: AppTheme.surface,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: const Icon(Icons.menu_book_rounded, color: AppTheme.primaryDark, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Panduan Pelaporan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                  ),
                  Text(
                    'Alur & Prosedur Monitoring Fasilitas UM',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: CampusBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Alur Monitoring Fasilitas Kampus',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppTheme.border, width: 1.2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _buildWorkflowStep(
                    step: '1',
                    icon: Icons.edit_note_rounded,
                    title: 'Dilaporkan',
                    desc: 'Mahasiswa memilih gedung dan mengisi deskripsi ruangan serta foto kendala.',
                    color: ReportStatus.dilaporkan.color,
                    bg: ReportStatus.dilaporkan.containerColor,
                  ),
                  const Divider(height: 24, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '2',
                    icon: Icons.manage_accounts_rounded,
                    title: 'Diproses',
                    desc: 'Admin sarpras memverifikasi laporan, menentukan tingkat urgensi, dan menugaskan teknisi.',
                    color: ReportStatus.diproses.color,
                    bg: ReportStatus.diproses.containerColor,
                  ),
                  const Divider(height: 24, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '3',
                    icon: Icons.build_circle_rounded,
                    title: 'Diperbaiki',
                    desc: 'Teknisi menyelesaikan perbaikan fisik di lapangan dan menyertakan foto bukti pekerjaan.',
                    color: ReportStatus.diperbaiki.color,
                    bg: ReportStatus.diperbaiki.containerColor,
                  ),
                  const Divider(height: 24, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '4',
                    icon: Icons.check_circle_rounded,
                    title: 'Selesai',
                    desc: 'Mahasiswa mengonfirmasi perbaikan tuntas dan memberikan rating kepuasan (1-5 bintang).',
                    color: ReportStatus.selesai.color,
                    bg: ReportStatus.selesai.containerColor,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Tips Pelaporan Efektif
          const Text(
            'Tips Pelaporan Efektif',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),
          _buildTipCard(
            icon: Icons.camera_alt_outlined,
            title: 'Sertakan Foto Jelas',
            desc: 'Ambil foto yang memperlihatkan kondisi kendala dan lingkungan sekitarnya agar teknisi dapat menyiapkan peralatan dengan tepat.',
            color: AppTheme.primaryDark,
          ),
          const SizedBox(height: 8),
          _buildTipCard(
            icon: Icons.pin_drop_outlined,
            title: 'Cantumkan Ruangan Spesifik',
            desc: 'Tuliskan nomor ruangan secara akurat (contoh: Lab B Lt. 2 atau Ruang 302 Gedung Putih) agar tim penanganan langsung menuju lokasi.',
            color: const Color(0xFF2563EB),
          ),
          const SizedBox(height: 8),
          _buildTipCard(
            icon: Icons.star_border_rounded,
            title: 'Konfirmasi dan Beri Ulasan',
            desc: 'Setelah teknisi menandai pekerjaan selesai, cek fisik fasilitas dan konfirmasi penyelesaian agar data fasilitas kampus selalu akurat.',
            color: const Color(0xFFD97706),
          ),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}

  Widget _buildTipCard({
    required IconData icon,
    required String title,
    required String desc,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 1.2),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkflowStep({
    required String step,
    required IconData icon,
    required String title,
    required String desc,
    required Color color,
    required Color bg,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
          ),
          child: Text(
            step,
            style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                desc,
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
