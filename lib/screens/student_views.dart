import 'package:flutter/material.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import 'create_report_dialog.dart';
import 'report_detail_screen.dart';

// ==========================================
// 1. BERANDA MAHASISWA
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

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Card Profil Mahasiswa & Kampus
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF15803D), Color(0xFF059669)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/logo_mulia.png',
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) => const Icon(Icons.school, color: Colors.white),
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
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'NIM: ${user?.nim ?? "-"} • ${user?.prodi ?? "S1 Informatika"} (${user?.kelas ?? "-"})',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Portal Monitoring Fasilitas Kampus Universitas Mulia',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tombol Utama Besar: Laporkan Kerusakan
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 1,
                  ),
                  icon: const Icon(Icons.add_circle_outline, size: 22),
                  label: const Text(
                    'Laporkan Kerusakan Fasilitas',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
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
              const SizedBox(height: 20),

              // Banner Konfirmasi Diperbaiki jika ada
              if (needsConfirmation.isNotEmpty) ...[
                Card(
                  color: AppTheme.accent.withValues(alpha: 0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.4), width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.build_circle, color: AppTheme.accent, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${needsConfirmation.length} Laporan Telah Selesai Diperbaiki',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppTheme.accent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${needsConfirmation.first.title} (${needsConfirmation.first.code}). Silakan konfirmasi hasil pekerjaan teknisi.',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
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
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Ringkasan Status Laporan Saya
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ringkasan Laporan Saya',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateToTab(1),
                    child: const Text('Buka Semua'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _buildStatTile(
                    label: 'Dilaporkan',
                    count: myReports.where((r) => r.status == ReportStatus.dilaporkan).length,
                    color: ReportStatus.dilaporkan.color,
                    bg: ReportStatus.dilaporkan.containerColor,
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Diproses',
                    count: myReports.where((r) => r.status == ReportStatus.diproses).length,
                    color: ReportStatus.diproses.color,
                    bg: ReportStatus.diproses.containerColor,
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Diperbaiki',
                    count: myReports.where((r) => r.status == ReportStatus.diperbaiki).length,
                    color: ReportStatus.diperbaiki.color,
                    bg: ReportStatus.diperbaiki.containerColor,
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Selesai',
                    count: myReports.where((r) => r.status == ReportStatus.selesai).length,
                    color: ReportStatus.selesai.color,
                    bg: ReportStatus.selesai.containerColor,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Transparansi Fasilitas Kampus UM (Laporan Mahasiswa Lain)
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Transparansi Fasilitas Kampus UM',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateToTab(1),
                    child: const Text('Buka Laporan'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Status Penanganan Seluruh Mahasiswa',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _buildStatTile(
                            label: 'Diproses',
                            count: reports.where((r) => r.status == ReportStatus.diproses).length,
                            color: ReportStatus.diproses.color,
                            bg: ReportStatus.diproses.containerColor,
                          ),
                          const SizedBox(width: 8),
                          _buildStatTile(
                            label: 'Diperbaiki',
                            count: reports.where((r) => r.status == ReportStatus.diperbaiki).length,
                            color: ReportStatus.diperbaiki.color,
                            bg: ReportStatus.diperbaiki.containerColor,
                          ),
                          const SizedBox(width: 8),
                          _buildStatTile(
                            label: 'Selesai',
                            count: reports.where((r) => r.status == ReportStatus.selesai).length,
                            color: ReportStatus.selesai.color,
                            bg: ReportStatus.selesai.containerColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primary,
                          side: const BorderSide(color: AppTheme.primary),
                          minimumSize: const Size.fromHeight(40),
                        ),
                        icon: const Icon(Icons.travel_explore, size: 16),
                        label: const Text(
                          'Pantau Laporan Diproses, Diperbaiki & Selesai',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () => onNavigateToTab(1),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Tingkat Urgensi Penanganan Sarpras (Tanpa Estimasi Waktu sesuai instruksi)
              const Text(
                'Tingkat Urgensi Penanganan Fasilitas',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _buildPriorityRow(
                        urgency: 'Darurat',
                        cases: 'Korsleting, kebocoran pipa utama, bahaya keselamatan fisik',
                        color: ReportPriority.darurat.color,
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildPriorityRow(
                        urgency: 'Tinggi',
                        cases: 'Proyektor mati saat kuliah, Wi-Fi kelas padam, lampu ruang ujian',
                        color: ReportPriority.tinggi.color,
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildPriorityRow(
                        urgency: 'Sedang',
                        cases: 'AC tidak dingin, kursi patah, stop kontak longgar',
                        color: ReportPriority.sedang.color,
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildPriorityRow(
                        urgency: 'Rendah',
                        cases: 'Kerusakan kosmetik ringan, cat dinding mengelupas, pintu seret',
                        color: ReportPriority.rendah.color,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatTile({
    required String label,
    required int count,
    required Color color,
    required Color bg,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityRow({
    required String urgency,
    required String cases,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                urgency,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                cases,
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ],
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

class _StudentReportsListScreenState extends State<StudentReportsListScreen> {
  int _selectedTab = 0; // 0: Laporan Saya, 1: Semua Mahasiswa (Diproses, Diperbaiki, Selesai)
  ReportStatus? _filterStatus;
  String? _filterBuilding;
  String _searchQuery = '';
  final _searchController = TextEditingController();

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
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Padding(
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

                      // Search Bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search, size: 20),
                            hintText: _selectedTab == 0
                                ? 'Cari kode laporan, judul, atau ruangan...'
                                : 'Cari kode, nama pelapor, gedung, atau ruangan...',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (val) => setState(() => _searchQuery = val.trim()),
                        ),
                      ),

                      // Filter Sejajar: Status & Gedung (Muncul ke Bawah saat Diklik)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Row(
                          children: [
                            // 1. Dropdown Filter Status
                            Expanded(
                              child: _buildStatusDropdown(availableStatusFilters),
                            ),
                            const SizedBox(width: 8),
                            // 2. Dropdown Filter Gedung
                            Expanded(
                              child: _buildBuildingDropdown(),
                            ),
                            // 3. Tombol Reset Cepat (Jika ada filter aktif)
                            if (_filterStatus != null || _filterBuilding != null) ...[
                              const SizedBox(width: 8),
                              Tooltip(
                                message: 'Reset Filter',
                                child: InkWell(
                                  onTap: () => setState(() {
                                    _filterStatus = null;
                                    _filterBuilding = null;
                                  }),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    height: 40,
                                    width: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: const Color(0xFFFCA5A5)),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.filter_alt_off_rounded,
                                      size: 18,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Daftar Laporan
                Expanded(
                  child: displayedReports.isEmpty
                      ? Center(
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
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        // Prioritas Pill
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: report.priority.color.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            report.priority.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: report.priority.color,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            report.code,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: report.status.containerColor,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(report.status.icon, size: 12, color: report.status.color),
                                              const SizedBox(width: 4),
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
                                    if (report.status == ReportStatus.selesai && report.rating != null) ...[
                                      const SizedBox(height: 6),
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
                                              'Rating: ${report.rating}/5',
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
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Lapor Baru'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateReportScreen(repository: widget.repository),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildStatusDropdown(List<ReportStatus> availableStatuses) {
    final hasFilter = _filterStatus != null;
    final activeColor = hasFilter ? _filterStatus!.color : AppTheme.textSecondary;
    final activeBg = hasFilter ? _filterStatus!.containerColor : const Color(0xFFF8FAFC);
    final activeBorder = hasFilter ? _filterStatus!.color : AppTheme.border;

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
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: activeBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: activeBorder, width: hasFilter ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(
                hasFilter ? _filterStatus!.icon : Icons.filter_list_rounded,
                size: 16,
                color: activeColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _filterStatus?.label ?? 'Semua Status',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: hasFilter ? FontWeight.bold : FontWeight.w600,
                    color: hasFilter ? _filterStatus!.color : AppTheme.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: activeColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBuildingDropdown() {
    final hasFilter = _filterBuilding != null;
    final activeColor = hasFilter ? AppTheme.primary : AppTheme.textSecondary;
    final activeBg = hasFilter ? AppTheme.primaryContainer : const Color(0xFFF8FAFC);
    final activeBorder = hasFilter ? AppTheme.primary : AppTheme.border;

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
            ...FacilityMockData.buildings.map((bldg) {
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
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: activeBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: activeBorder, width: hasFilter ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_city_rounded,
                size: 16,
                color: activeColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _filterBuilding ?? 'Semua Gedung',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: hasFilter ? FontWeight.bold : FontWeight.w600,
                    color: hasFilter ? AppTheme.primary : AppTheme.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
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
      appBar: AppBar(
        title: const Text('Panduan Pelaporan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Alur Monitoring Fasilitas Kampus',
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
                    desc: 'Mahasiswa memilih gedung dan mengisi deskripsi ruangan serta foto kendala.',
                    color: ReportStatus.dilaporkan.color,
                  ),
                  const Divider(height: 20, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '2',
                    title: 'Diproses',
                    desc: 'Admin sarpras memverifikasi laporan, menentukan tingkat urgensi, dan menugaskan teknisi.',
                    color: ReportStatus.diproses.color,
                  ),
                  const Divider(height: 20, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '3',
                    title: 'Diperbaiki',
                    desc: 'Teknisi menyelesaikan perbaikan fisik di lapangan dan menyertakan foto bukti pekerjaan.',
                    color: ReportStatus.diperbaiki.color,
                  ),
                  const Divider(height: 20, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '4',
                    title: 'Selesai',
                    desc: 'Mahasiswa mengonfirmasi perbaikan tuntas dan memberikan rating kepuasan (1-5 bintang).',
                    color: ReportStatus.selesai.color,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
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
