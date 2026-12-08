import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_ticket_card.dart';
import 'create_report_dialog.dart';
import 'report_detail_screen.dart';

// Beranda Mahasiswa
class StudentHomeScreen extends StatelessWidget {
  final FacilityRepository repository;
  final ValueChanged<int> onNavigateToTab;
  final VoidCallback? onOpenCampusTransparency;

  const StudentHomeScreen({
    super.key,
    required this.repository,
    required this.onNavigateToTab,
    this.onOpenCampusTransparency,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final user = repository.currentUser;
        final reports = repository.reports;
        final myReports = reports.where((r) => r.reporterNim == (user?.nim ?? '')).toList();
        final needsConfirmation =
            myReports.where((r) => r.isWaitingStudentConfirmation).toList();
        final activeMyReports = myReports
            .where((r) => !r.isTrulyCompleted && r.status != ReportStatus.ditolak)
            .length;

        final campusProcessing = reports.where((r) => r.status == ReportStatus.diproses).length;
        final campusRepaired = reports.where((r) => r.status == ReportStatus.diperbaiki).length;
        final campusFinished = reports.where((r) => r.status == ReportStatus.selesai).length;

        return CampusBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 112),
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
                                'NIM: ${user?.nim ?? "-"} • ${user?.prodi ?? "-"}',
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
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        activeMyReports > 0
                            ? '$activeMyReports laporan kamu sedang dipantau'
                            : 'Layanan Sarpras Universitas Mulia',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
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
                              '${needsConfirmation.length} Laporan Menunggu Konfirmasi Kamu',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${needsConfirmation.first.title} (${needsConfirmation.first.code}). Konfirmasi apakah perbaikan sudah benar-benar tuntas.',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Color(0xFF78350F), height: 1.3),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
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
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 44),
                                child: const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Text(
                                      'Konfirmasi & Nilai Sekarang',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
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
                      'Lihat Semua',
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
                    onPressed: onOpenCampusTransparency ?? () => onNavigateToTab(1),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryDark,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    ),
                    child: const Text(
                      'Buka Laporan',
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
                          onTap: onOpenCampusTransparency ?? () => onNavigateToTab(1),
                        ),
                        const SizedBox(width: 8),
                        _buildStatTile(
                          label: 'Diperbaiki',
                          count: campusRepaired,
                          color: ReportStatus.diperbaiki.color,
                          bg: ReportStatus.diperbaiki.containerColor,
                          onTap: onOpenCampusTransparency ?? () => onNavigateToTab(1),
                        ),
                        const SizedBox(width: 8),
                        _buildStatTile(
                          label: 'Selesai',
                          count: campusFinished,
                          color: ReportStatus.selesai.color,
                          bg: ReportStatus.selesai.containerColor,
                          onTap: onOpenCampusTransparency ?? () => onNavigateToTab(1),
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
                        onPressed: onOpenCampusTransparency ?? () => onNavigateToTab(1),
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
                      color: AppTheme.accent,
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

// Daftar Laporan Mahasiswa & Transparansi Kampus
class StudentReportsListScreen extends StatefulWidget {
  final FacilityRepository repository;
  final int preferredSubTab;
  final int subTabVersion;

  const StudentReportsListScreen({
    super.key,
    required this.repository,
    this.preferredSubTab = 0,
    this.subTabVersion = 0,
  });

  @override
  State<StudentReportsListScreen> createState() => _StudentReportsListScreenState();
}

class _StudentReportsListScreenState extends State<StudentReportsListScreen> {
  late int _selectedTab; // 0: Laporan Saya, 1: Semua Mahasiswa (Diproses, Diperbaiki, Selesai)
  ReportStatus? _filterStatus;
  String? _filterBuilding;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.preferredSubTab;
  }

  @override
  void didUpdateWidget(covariant StudentReportsListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabVersion != widget.subTabVersion) {
      setState(() {
        _selectedTab = widget.preferredSubTab;
        _filterStatus = null;
      });
    }
  }

  @override
  void dispose() {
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
                      ExpandableReportFilterBar(
                        availableStatuses: availableStatusFilters,
                        buildings: widget.repository.buildings,
                        selectedStatus: _filterStatus,
                        selectedBuilding: _filterBuilding,
                        searchQuery: _searchQuery,
                        searchController: _searchController,
                        searchHint: _selectedTab == 0
                            ? 'Cari kode, judul, ruangan...'
                            : 'Cari kode, pelapor, gedung...',
                        onStatusChanged: (st) => setState(() => _filterStatus = st),
                        onBuildingChanged: (bldg) => setState(() => _filterBuilding = bldg),
                        onSearchChanged: (q) => setState(() => _searchQuery = q),
                        onResetFilters: () => setState(() {
                          _filterStatus = null;
                          _filterBuilding = null;
                          _searchQuery = '';
                          _searchController.clear();
                        }),
                      ),
                    ],
                  ),
                ),

                // Daftar Laporan
                Expanded(
                  child: RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: widget.repository.refresh,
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
                                        if (_filterStatus != null || _filterBuilding != null || _searchQuery.isNotEmpty) ...[
                                          const SizedBox(height: 14),
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppTheme.primaryDark,
                                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                            ),
                                            icon: const Icon(Icons.refresh_rounded, size: 16),
                                            label: const Text('Reset Semua Filter'),
                                            onPressed: () {
                                              setState(() {
                                                _filterStatus = null;
                                                _filterBuilding = null;
                                                _searchQuery = '';
                                                _searchController.clear();
                                              });
                                            },
                                          ),
                                        ],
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
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                            itemCount: displayedReports.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, idx) {
                              final report = displayedReports[idx];
                              void openDetail() {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReportDetailScreen(
                                      reportId: report.id,
                                      repository: widget.repository,
                                    ),
                                  ),
                                );
                              }

                              final alreadySupported = widget.repository.hasSupportedReport(report.id);
                              final isOwnReport = report.reporterNim == currentNim;

                              return ReportTicketCard(
                                report: report,
                                categoryIcon: getReportCategoryIcon(
                                  report.categoryId,
                                  categories: widget.repository.categories,
                                ),
                                categoryColor: getReportCategoryColor(report.categoryId),
                                timeLabel: _formatDate(report.createdAt),
                                showReporter: _selectedTab == 1,
                                showProgressStepper: true,
                                showUnratedHint: _selectedTab == 0,
                                onTap: openDetail,
                                footerActions: (_selectedTab == 1 && report.status != ReportStatus.selesai)
                                    ? Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: alreadySupported
                                                    ? AppTheme.textSecondary
                                                    : AppTheme.accent,
                                                side: BorderSide(
                                                  color: alreadySupported
                                                      ? AppTheme.border
                                                      : AppTheme.accent,
                                                ),
                                                minimumSize: const Size(0, 44),
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                              ),
                                              icon: Icon(
                                                alreadySupported
                                                    ? Icons.check_circle_outline_rounded
                                                    : Icons.thumb_up_alt_outlined,
                                                size: 15,
                                              ),
                                              label: Text(
                                                isOwnReport
                                                    ? 'Laporan Saya (${report.meTooCount})'
                                                    : (alreadySupported
                                                        ? 'Sudah Didukung (${report.meTooCount})'
                                                        : 'Saya Juga Mengalami (${report.meTooCount})'),
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              onPressed: alreadySupported
                                                  ? null
                                                  : () {
                                                      final ok = widget.repository.supportExistingReport(report.id);
                                                      ScaffoldMessenger.of(context).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            ok
                                                                ? 'Dukungan kamu untuk ${report.code} berhasil ditambahkan!'
                                                                : 'Kamu sudah mendukung laporan ${report.code}.',
                                                          ),
                                                          duration: const Duration(seconds: 2),
                                                        ),
                                                      );
                                                    },
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppTheme.textPrimary,
                                              side: const BorderSide(color: AppTheme.border),
                                              minimumSize: const Size(76, 44),
                                              padding: const EdgeInsets.symmetric(horizontal: 14),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                            ),
                                            onPressed: openDetail,
                                            child: const Text(
                                              'Detail',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        ],
                                      )
                                    : null,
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

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

// Panduan Pelaporan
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
                border: Border.all(color: AppTheme.mintAccent),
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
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
                    desc: 'Admin sarpras memverifikasi laporan dan meneruskannya ke antrian tim teknisi untuk diambil pelaksananya.',
                    color: ReportStatus.diproses.color,
                    bg: ReportStatus.diproses.containerColor,
                  ),
                  const Divider(height: 24, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '3',
                    icon: Icons.build_circle_rounded,
                    title: 'Diperbaiki',
                    desc: 'Teknisi yang bertugas menyelesaikan perbaikan fisik di lapangan dengan menyertakan foto bukti pekerjaan.',
                    color: ReportStatus.diperbaiki.color,
                    bg: ReportStatus.diperbaiki.containerColor,
                  ),
                  const Divider(height: 24, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '4',
                    icon: Icons.check_circle_rounded,
                    title: 'Selesai',
                    desc: 'Teknisi menandai laporan selesai (4/4), lalu mahasiswa wajib mengonfirmasi tuntas dan memberi ulasan kepuasan.',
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
            color: AppTheme.accent,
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
