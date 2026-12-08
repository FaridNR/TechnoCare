import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_ticket_card.dart';
import 'report_detail_screen.dart';

// Dashboard Antrian Admin
class AdminDashboardScreen extends StatefulWidget {
  final FacilityRepository repository;

  const AdminDashboardScreen({super.key, required this.repository});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  ReportStatus? _filterStatus = ReportStatus.dilaporkan;
  String? _filterBuilding;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes.clamp(1, 60)} mnt lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }

  void _showStatusUpdateModal(FacilityReport report) {
    showAdminStatusUpdateSheet(
      context: context,
      repository: widget.repository,
      report: report,
      onUpdated: (updatedStatus) {
        if (!mounted) return;
        setState(() {
          _filterStatus = updatedStatus;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final allReports = widget.repository.reports;
        final filteredReports = allReports.where((r) {
          final matchStatus = _filterStatus == null || r.status == _filterStatus;
          final matchBuilding = _filterBuilding == null || r.building == _filterBuilding;
          final matchSearch = _searchQuery.isEmpty ||
              r.code.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.reporterName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.room.toLowerCase().contains(_searchQuery.toLowerCase());

          return matchStatus && matchBuilding && matchSearch;
        }).toList();

        final adminUser = widget.repository.currentUser;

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
                  child: const Icon(Icons.shield_outlined, color: AppTheme.primaryDark, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Antrian Sarpras UM',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        '${adminUser?.name ?? "Admin Sarpras"} • Biro Sarana & Prasarana',
                        style: const TextStyle(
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
            child: Column(
              children: [
                // Metric Summary Strip (Interactive Quick Filter)
              Container(
                color: AppTheme.surface,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    ReportStatusMetricTile(
                      label: 'Dilaporkan',
                      count: allReports.where((r) => r.status == ReportStatus.dilaporkan).length,
                      color: ReportStatus.dilaporkan.color,
                      bg: ReportStatus.dilaporkan.containerColor,
                      isSelected: _filterStatus == ReportStatus.dilaporkan,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.dilaporkan ? null : ReportStatus.dilaporkan;
                      }),
                    ),
                    const SizedBox(width: 6),
                    ReportStatusMetricTile(
                      label: 'Diproses',
                      count: allReports.where((r) => r.status == ReportStatus.diproses).length,
                      color: ReportStatus.diproses.color,
                      bg: ReportStatus.diproses.containerColor,
                      isSelected: _filterStatus == ReportStatus.diproses,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.diproses ? null : ReportStatus.diproses;
                      }),
                    ),
                    const SizedBox(width: 6),
                    ReportStatusMetricTile(
                      label: 'Diperbaiki',
                      count: allReports.where((r) => r.status == ReportStatus.diperbaiki).length,
                      color: ReportStatus.diperbaiki.color,
                      bg: ReportStatus.diperbaiki.containerColor,
                      isSelected: _filterStatus == ReportStatus.diperbaiki,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.diperbaiki ? null : ReportStatus.diperbaiki;
                      }),
                    ),
                    const SizedBox(width: 6),
                    ReportStatusMetricTile(
                      label: 'Selesai',
                      count: allReports.where((r) => r.status == ReportStatus.selesai).length,
                      color: ReportStatus.selesai.color,
                      bg: ReportStatus.selesai.containerColor,
                      isSelected: _filterStatus == ReportStatus.selesai,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.selesai ? null : ReportStatus.selesai;
                      }),
                    ),
                  ],
                ),
              ),

              // Filter & Search Bar (seragam dengan role mahasiswa)
              Container(
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(bottom: BorderSide(color: AppTheme.border, width: 1)),
                ),
                child: ExpandableReportFilterBar(
                  availableStatuses: ReportStatus.values,
                  buildings: widget.repository.buildings,
                  selectedStatus: _filterStatus,
                  selectedBuilding: _filterBuilding,
                  searchQuery: _searchQuery,
                  searchController: _searchController,
                  searchHint: 'Cari tiket, pelapor, ruangan...',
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
              ),

              // Daftar Antrian
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.primary,
                  onRefresh: widget.repository.refresh,
                  child: filteredReports.isEmpty
                      ? LayoutBuilder(
                          builder: (context, constraints) => SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minHeight: constraints.maxHeight),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryContainer,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppTheme.mintAccent),
                                ),
                                child: const Icon(Icons.inbox_rounded, size: 32, color: AppTheme.primaryDark),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Tidak Ada Tiket di Antrian Ini',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Semua laporan dengan filter ini sudah selesai atau belum ada keluhan baru.',
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                              if (_filterStatus != null || _filterBuilding != null || _searchQuery.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primaryDark,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  ),
                                  icon: const Icon(Icons.refresh_rounded, size: 16),
                                  label: const Text('Tampilkan Semua Tiket'),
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
                    ),
                  )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredReports.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final report = filteredReports[idx];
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

                          final isEditableByAdmin = report.status == ReportStatus.dilaporkan;

                          return ReportTicketCard(
                            report: report,
                            categoryIcon: getReportCategoryIcon(
                              report.categoryId,
                              categories: widget.repository.categories,
                            ),
                            categoryColor: getReportCategoryColor(report.categoryId),
                            timeLabel: _timeAgo(report.createdAt),
                            showReporter: true,
                            showProgressStepper: false,
                            onTap: openDetail,
                            footerActions: !isEditableByAdmin
                                ? SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.textPrimary,
                                        side: const BorderSide(color: AppTheme.border, width: 1.2),
                                        minimumSize: const Size.fromHeight(44),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      icon: const Icon(Icons.visibility_outlined, size: 16),
                                      label: Text(
                                        report.status == ReportStatus.diproses &&
                                                (report.assignedTechnician == null ||
                                                    report.assignedTechnician!.trim().isEmpty)
                                            ? 'Lihat Detail Tiket (Menunggu Teknisi)'
                                            : 'Lihat Detail Tiket',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                      onPressed: openDetail,
                                    ),
                                  )
                                : Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.primaryDark,
                                            foregroundColor: Colors.white,
                                            minimumSize: const Size.fromHeight(44),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                          icon: const Icon(Icons.edit_note_rounded, size: 18),
                                          label: const Text(
                                            'Perbarui Status',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                          ),
                                          onPressed: () => _showStatusUpdateModal(report),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppTheme.textPrimary,
                                          side: const BorderSide(color: AppTheme.border, width: 1.2),
                                          minimumSize: const Size(92, 44),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
                                        label: const Text(
                                          'Detail',
                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                        onPressed: openDetail,
                                      ),
                                    ],
                                  ),
                          );
                        },
                      ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
}

/// Kartu metrik status interaktif yang dipakai bersama di dashboard Admin dan Teknisi.
class ReportStatusMetricTile extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color bg;
  final bool isSelected;
  final VoidCallback onTap;

  const ReportStatusMetricTile({
    super.key,
    required this.label,
    required this.count,
    required this.color,
    required this.bg,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: isSelected ? color : bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? color : color.withValues(alpha: 0.25),
                width: isSelected ? 1.8 : 1.0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : color,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Dashboard Statistik & SLA
class AdminStatsScreen extends StatefulWidget {
  final FacilityRepository repository;
  final bool isTechnicianScope;

  const AdminStatsScreen({
    super.key,
    required this.repository,
    this.isTechnicianScope = false,
  });

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  ReportStatus? _selectedStatus;
  String? _selectedBuilding;
  bool _hideZeroCategories = false;

  String _escapeCsv(String value) {
    var cleaned = value.replaceAll('"', '""').replaceAll('\n', ' ').replaceAll('\r', ' ');
    final trimmedStart = cleaned.trimLeft();
    if (trimmedStart.isNotEmpty &&
        ('=+-@\t'.contains(trimmedStart[0]))) {
      cleaned = "'$cleaned";
    }
    return '"$cleaned"';
  }

  Future<void> _copyCsvRecap(List<FacilityReport> reports) async {
    final buffer = StringBuffer()
      ..writeln('Kode,Pelapor,NIM,Kategori,Gedung,Ruangan,Judul,Status,Teknisi,Rating');
    for (final r in reports) {
      buffer.writeln([
        _escapeCsv(r.code),
        _escapeCsv(r.reporterName),
        _escapeCsv(r.reporterNim),
        _escapeCsv(r.categoryName),
        _escapeCsv(r.building),
        _escapeCsv(r.room),
        _escapeCsv(r.title),
        _escapeCsv(r.status.label),
        _escapeCsv(r.assignedTechnician ?? '-'),
        r.rating?.toString() ?? '-',
      ].join(','));
    }

    var copied = true;
    try {
      await Clipboard.setData(ClipboardData(text: buffer.toString()));
    } catch (_) {
      copied = false;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.primaryDark,
        content: Text(
          !copied
              ? 'Gagal menyalin rekap CSV ke clipboard.'
              : (reports.isEmpty
                  ? 'Header rekap CSV disalin ke clipboard (belum ada laporan).'
                  : 'Rekap CSV (${reports.length} laporan) disalin ke clipboard.'),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final reports = widget.isTechnicianScope
            ? widget.repository.reports
                .where((r) =>
                    r.status == ReportStatus.diproses ||
                    r.status == ReportStatus.diperbaiki ||
                    r.status == ReportStatus.selesai)
                .toList()
            : widget.repository.reports;
        final total = reports.length;
        final completed = reports.where((r) => r.isTrulyCompleted).length;
        final inProgress = reports
            .where((r) =>
                r.status == ReportStatus.diproses ||
                r.status == ReportStatus.diperbaiki ||
                r.isWaitingStudentConfirmation)
            .length;
        final rate = total > 0 ? (completed / total * 100).round() : 0;
        final rated = reports.where((r) => r.rating != null).toList();
        final avgRating = rated.isEmpty
            ? 0.0
            : rated.fold<int>(0, (sum, r) => sum + (r.rating ?? 0)) / rated.length;
        final healthScore = total > 0
            ? ((completed + (inProgress * 0.5)) / total * 100).round()
            : 0;
        final isCompactPhone = MediaQuery.sizeOf(context).width < 390;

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
                  child: const Icon(Icons.bar_chart_rounded, color: AppTheme.primaryDark, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isTechnicianScope
                            ? 'Statistik Kinerja Teknisi'
                            : 'Statistik & Kinerja Sarpras',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        widget.isTechnicianScope
                            ? 'Monitoring Perbaikan & Kepuasan Kampus UM'
                            : 'Analitik Laporan & Sebaran Kampus UM',
                        style: const TextStyle(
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildExecutiveHero(
                    total: total,
                    completed: completed,
                    inProgress: inProgress,
                    rate: rate,
                    avgRating: avgRating,
                    healthScore: healthScore,
                    isCompactPhone: isCompactPhone,
                  ),
                  const SizedBox(height: 18),

                  // 1. Diagram Batang Vertikal: Distribusi Status Penanganan
                  _buildStatusBarChartCard(reports: reports, total: total),
                  const SizedBox(height: 16),

                  // 2. Diagram Batang Horizontal Terurut: Statistik Kategori Fasilitas
                  _buildCategoryBarChartCard(reports: reports, total: total),
                  const SizedBox(height: 16),

                  // 3. Diagram Batang Bertumpuk: Sebaran Beban Kerusakan per Gedung
                  _buildBuildingBarChartCard(reports: reports, total: total),
                  const SizedBox(height: 18),

                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryDark,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.copy_all_rounded, size: 20),
                      label: const Text(
                        'Salin Rekap Laporan (.CSV)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => _copyCsvRecap(reports),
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

  Widget _buildExecutiveHero({
    required int total,
    required int completed,
    required int inProgress,
    required int rate,
    required double avgRating,
    required int healthScore,
    required bool isCompactPhone,
  }) {
    final kpis = [
      _ExecutiveKpiData(
        label: 'Total Masuk',
        value: '$total',
        icon: Icons.all_inbox_rounded,
      ),
      _ExecutiveKpiData(
        label: 'Tertangani',
        value: '$completed',
        badge: total > 0 ? '$rate%' : null,
        icon: Icons.task_alt_rounded,
      ),
      _ExecutiveKpiData(
        label: 'Proses Kerja',
        value: '$inProgress',
        icon: Icons.engineering_rounded,
      ),
      _ExecutiveKpiData(
        label: 'Kepuasan',
        value: avgRating > 0 ? avgRating.toStringAsFixed(1) : '-',
        badge: avgRating > 0 ? '/ 5' : null,
        icon: Icons.star_rounded,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF15803D), Color(0xFF0F4A25)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ringkasan Operasional Sarpras',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      total == 0
                          ? 'Belum ada laporan fasilitas yang masuk'
                          : '$completed dari $total laporan selesai ditindaklanjuti',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: Text(
                  total == 0 ? 'Belum ada data' : '$healthScore% Progres',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isCompactPhone)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _buildHeroMetricTile(kpis[0])),
                    const SizedBox(width: 8),
                    Expanded(child: _buildHeroMetricTile(kpis[1])),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildHeroMetricTile(kpis[2])),
                    const SizedBox(width: 8),
                    Expanded(child: _buildHeroMetricTile(kpis[3])),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                for (int i = 0; i < kpis.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _buildHeroMetricTile(kpis[i])),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildHeroMetricTile(_ExecutiveKpiData kpi) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(kpi.icon, color: AppTheme.mintAccent, size: 17),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                kpi.value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              if (kpi.badge != null) ...[
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    kpi.badge!,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.mintAccent,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            kpi.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.88),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBarChartCard({
    required List<FacilityReport> reports,
    required int total,
  }) {
    final statuses = widget.isTechnicianScope
        ? const [ReportStatus.diproses, ReportStatus.diperbaiki, ReportStatus.selesai]
        : ReportStatus.values;
    final counts = <ReportStatus, int>{
      for (final st in statuses)
        st: reports.where((r) => r.status == st).length,
    };
    final maxCount = counts.values.fold<int>(0, math.max);
    final yMax = maxCount <= 0 ? 4 : maxCount;
    final yMid = (yMax / 2).ceil();
    final activeStatus = (_selectedStatus != null && statuses.contains(_selectedStatus))
        ? _selectedStatus!
        : (total > 0
            ? counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key
            : statuses.first);
    final activeCount = counts[activeStatus] ?? 0;
    final activePercent = total > 0 ? (activeCount / total * 100).round() : 0;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppTheme.border, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildChartSectionHeader(
              icon: Icons.bar_chart_rounded,
              title: 'Diagram Status Penanganan',
              subtitle: 'Jumlah tiket di setiap tahap tindak lanjut',
              trailingText: '$total Tiket',
            ),
            const SizedBox(height: 14),
            if (total == 0)
              _buildChartEmptyBanner(
                'Belum ada laporan masuk. Diagram batang akan terisi saat laporan pertama dikirim.',
              )
            else ...[
              SizedBox(
                height: 184,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sumbu Y
                    SizedBox(
                      width: 26,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 18, bottom: 40),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('$yMax', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
                            Text('$yMid', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
                            const Text('0', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Area Batang & Gridline
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            top: 22,
                            bottom: 40,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(
                                3,
                                (_) => Container(
                                  height: 1,
                                  color: AppTheme.border.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: statuses.map((st) {
                              final count = counts[st] ?? 0;
                              final ratio = yMax > 0 ? (count / yMax).clamp(0.0, 1.0) : 0.0;
                              final isSelected = activeStatus == st;
                              const maxBarHeight = 104.0;
                              const maxFillHeight = 94.0;
                              final barHeight = count == 0 ? 4.0 : math.max(12.0, maxFillHeight * ratio);

                              return Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => setState(() => _selectedStatus = st),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          '$count',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                                            color: isSelected ? st.color : AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          height: maxBarHeight,
                                          alignment: Alignment.bottomCenter,
                                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? st.containerColor.withValues(alpha: 0.45)
                                                : AppTheme.surfaceMuted.withValues(alpha: 0.55),
                                            borderRadius: BorderRadius.circular(10),
                                            border: isSelected
                                                ? Border.all(color: st.color.withValues(alpha: 0.45), width: 1.2)
                                                : null,
                                          ),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 260),
                                            curve: Curves.easeOutCubic,
                                            width: double.infinity,
                                            height: barHeight,
                                            decoration: BoxDecoration(
                                              color: count == 0
                                                  ? AppTheme.border
                                                  : st.color,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Icon(st.icon, size: 14, color: st.color),
                                        const SizedBox(height: 2),
                                        Text(
                                          st.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                            color: isSelected ? st.color : AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: activeStatus.containerColor.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: activeStatus.color.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Icon(activeStatus.icon, size: 18, color: activeStatus.color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${activeStatus.label}: $activeCount dari $total tiket ($activePercent%)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBarChartCard({
    required List<FacilityReport> reports,
    required int total,
  }) {
    final masterCats = widget.repository.categories;
    final entries = masterCats.map((cat) {
      final count = reports.where((r) => r.categoryId == cat.id).length;
      return (category: cat, count: count);
    }).toList();

    final knownIds = masterCats.map((c) => c.id).toSet();
    final orphanIds = <String, String>{};
    for (final r in reports) {
      if (!knownIds.contains(r.categoryId)) {
        orphanIds.putIfAbsent(r.categoryId, () => r.categoryName);
      }
    }
    for (final orphan in orphanIds.entries) {
      final count = reports.where((r) => r.categoryId == orphan.key).length;
      entries.add((
        category: FacilityCategory(
          id: orphan.key,
          name: '${orphan.value} (Terhapus)',
          icon: Icons.category_outlined,
        ),
        count: count,
      ));
    }
    entries.sort((a, b) => b.count.compareTo(a.count));

    final visibleEntries = _hideZeroCategories
        ? entries.where((e) => e.count > 0).toList()
        : entries;
    final maxCount = entries.fold<int>(0, (prev, e) => math.max(prev, e.count));

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppTheme.border, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildChartSectionHeader(
                    icon: Icons.align_horizontal_left_rounded,
                    title: 'Diagram Kategori Fasilitas',
                    subtitle: 'Diurutkan dari jumlah laporan terbanyak',
                  ),
                ),
                if (total > 0) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(
                      _hideZeroCategories ? 'Terisi' : 'Semua',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _hideZeroCategories ? AppTheme.primaryDark : AppTheme.textSecondary,
                      ),
                    ),
                    selected: _hideZeroCategories,
                    selectedColor: AppTheme.primaryContainer,
                    backgroundColor: AppTheme.surfaceMuted,
                    side: BorderSide(
                      color: _hideZeroCategories ? AppTheme.primary : AppTheme.border,
                    ),
                    visualDensity: VisualDensity.compact,
                    onSelected: (val) => setState(() => _hideZeroCategories = val),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (total == 0)
              _buildChartEmptyBanner(
                'Belum ada keluhan per kategori. Grafik batang horizontal akan muncul sesuai kategori laporan.',
              )
            else if (visibleEntries.isEmpty)
              _buildChartEmptyBanner(
                'Semua kategori saat ini memiliki 0 laporan.',
              )
            else
              Column(
                children: List.generate(visibleEntries.length, (idx) {
                  final item = visibleEntries[idx];
                  final count = item.count;
                  final sharePercent = total > 0 ? (count / total * 100).round() : 0;
                  final barRatio = maxCount > 0 ? (count / maxCount).clamp(0.0, 1.0) : 0.0;
                  final isTop = idx == 0 && count > 0;

                  return Padding(
                    padding: EdgeInsets.only(bottom: idx == visibleEntries.length - 1 ? 0 : 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isTop ? AppTheme.primaryContainer : AppTheme.surfaceMuted,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                item.category.icon,
                                size: 15,
                                color: isTop ? AppTheme.primaryDark : AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            if (isTop) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Terbanyak',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Text(
                              '$count ($sharePercent%)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: count > 0 ? AppTheme.primaryDark : AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 12,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceMuted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.centerLeft,
                          child: AnimatedFractionallySizedBox(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            widthFactor: count == 0 ? 0.0 : math.max(0.05, barRatio),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isTop ? AppTheme.primary : AppTheme.secondary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuildingBarChartCard({
    required List<FacilityReport> reports,
    required int total,
  }) {
    final buildings = List<String>.from(widget.repository.buildings);
    for (final r in reports) {
      if (!buildings.contains(r.building)) {
        buildings.add(r.building);
      }
    }
    final stats = buildings.map((bldg) {
      final bldgReports = reports.where((r) => r.building == bldg).toList();
      final done = bldgReports.where((r) => r.isTrulyCompleted).length;
      final active = bldgReports
          .where((r) => !r.isTrulyCompleted && r.status != ReportStatus.ditolak)
          .length;
      final rejected = bldgReports.where((r) => r.status == ReportStatus.ditolak).length;
      return (
        building: bldg,
        total: bldgReports.length,
        done: done,
        active: active,
        other: rejected,
      );
    }).toList();

    final maxBldg = stats.fold<int>(0, (prev, s) => math.max(prev, s.total));
    final yMax = maxBldg <= 0 ? 4 : maxBldg;
    final selectedName = _selectedBuilding != null && buildings.contains(_selectedBuilding)
        ? _selectedBuilding!
        : (stats.isNotEmpty
            ? (stats.reduce((a, b) => a.total >= b.total ? a : b)).building
            : '');
    final selectedStat = stats.where((s) => s.building == selectedName).firstOrNull;
    final needsHorizontalScroll = stats.length > 5;

    Widget buildBarsRow() {
      final children = stats.map((s) {
        final isSelected = s.building == selectedName;
        const maxBarHeight = 104.0;
        const maxFillHeight = 94.0;
        final totalRatio = yMax > 0 ? (s.total / yMax).clamp(0.0, 1.0) : 0.0;
        final totalHeight = s.total == 0 ? 4.0 : math.max(14.0, maxFillHeight * totalRatio);
        final doneHeight = s.total > 0 ? totalHeight * (s.done / s.total) : 0.0;
        final activeHeight = s.total > 0 ? totalHeight * (s.active / s.total) : 0.0;
        final rejectedHeight = s.total > 0 ? totalHeight * (s.other / s.total) : 0.0;
        final shortLabel = s.building.replaceFirst('Gedung ', '');

        final barItem = InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _selectedBuilding = s.building),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '${s.total}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                    color: isSelected ? AppTheme.primaryDark : AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: maxBarHeight,
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primaryContainer.withValues(alpha: 0.45)
                        : AppTheme.surfaceMuted.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: AppTheme.primary.withValues(alpha: 0.45), width: 1.2)
                        : null,
                  ),
                  child: s.total == 0
                      ? Container(
                          width: double.infinity,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.border,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: double.infinity,
                            height: totalHeight,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (rejectedHeight > 0)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    height: rejectedHeight,
                                    width: double.infinity,
                                    color: ReportStatus.ditolak.color,
                                  ),
                                if (activeHeight > 0)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    height: activeHeight,
                                    width: double.infinity,
                                    color: AppTheme.accent,
                                  ),
                                if (doneHeight > 0)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    height: doneHeight,
                                    width: double.infinity,
                                    color: AppTheme.primary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? AppTheme.primaryDark : AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );

        return needsHorizontalScroll
            ? SizedBox(width: 64, child: barItem)
            : Expanded(child: barItem);
      }).toList();

      return needsHorizontalScroll
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: children),
            )
          : Row(crossAxisAlignment: CrossAxisAlignment.end, children: children);
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppTheme.border, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildChartSectionHeader(
              icon: Icons.apartment_rounded,
              title: 'Sebaran Beban Kerusakan per Gedung',
              subtitle: 'Perbandingan laporan aktif vs tuntas tiap gedung',
              trailingText: '${buildings.length} Gedung',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _buildLegendItem(
                  color: AppTheme.primary,
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Tuntas',
                ),
                _buildLegendItem(
                  color: AppTheme.accent,
                  icon: Icons.pending_actions_rounded,
                  label: 'Aktif / Proses',
                ),
                if (!widget.isTechnicianScope)
                  _buildLegendItem(
                    color: ReportStatus.ditolak.color,
                    icon: Icons.cancel_outlined,
                    label: 'Ditolak',
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (total == 0)
              _buildChartEmptyBanner(
                'Belum ada beban kerusakan tercatat di gedung manapun.',
              )
            else ...[
              SizedBox(
                height: 166,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 26,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 18, bottom: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('$yMax', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
                            Text('${(yMax / 2).ceil()}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
                            const Text('0', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            top: 22,
                            bottom: 24,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(
                                3,
                                (_) => Container(
                                  height: 1,
                                  color: AppTheme.border.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                          buildBarsRow(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (selectedStat != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.apartment_rounded, size: 17, color: AppTheme.primaryDark),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          selectedStat.other > 0
                              ? '${selectedStat.building}: ${selectedStat.done} tuntas, ${selectedStat.active} aktif, ${selectedStat.other} ditolak dari ${selectedStat.total} laporan'
                              : '${selectedStat.building}: ${selectedStat.done} tuntas, ${selectedStat.active} aktif dari ${selectedStat.total} laporan',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChartSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    String? trailingText,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppTheme.primaryDark),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (trailingText != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text(
              trailingText,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryDark,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 5),
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildChartEmptyBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.insert_chart_outlined_rounded, size: 22, color: AppTheme.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExecutiveKpiData {
  final String label;
  final String value;
  final String? badge;
  final IconData icon;

  const _ExecutiveKpiData({
    required this.label,
    required this.value,
    this.badge,
    required this.icon,
  });
}

// Master Data Gedung & Fasilitas
class AdminMasterDataScreen extends StatelessWidget {
  final FacilityRepository? repository;

  const AdminMasterDataScreen({super.key, this.repository});

  void _showAddOrEditBuildingDialog(BuildContext context, FacilityRepository repo, [String? existingBuilding]) {
    final isEdit = existingBuilding != null;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => DialogControllerScope(
        initialTexts: [existingBuilding ?? ''],
        builder: (_, controllers) {
          final controller = controllers[0];
          return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(isEdit ? 'Edit Nama Gedung' : 'Tambah Gedung Baru'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Gedung',
                  hintText: 'Contoh: Gedung Rektorat Baru',
                  prefixIcon: Icon(Icons.apartment_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama gedung wajib diisi';
                  }
                  final clean = val.trim();
                  final isDuplicate = repo.buildings.any(
                    (b) => (!isEdit || b.toLowerCase() != existingBuilding.toLowerCase()) &&
                        b.toLowerCase() == clean.toLowerCase(),
                  );
                  if (isDuplicate) {
                    return 'Gedung dengan nama ini sudah ada';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
            },
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryDark),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final newName = controller.text.trim();
                bool ok = false;
                if (isEdit) {
                  ok = repo.updateBuilding(existingBuilding, newName);
                } else {
                  ok = repo.addBuilding(newName);
                }
                if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? (isEdit ? 'Gedung berhasil diperbarui!' : 'Gedung baru berhasil ditambahkan!')
                        : 'Gagal memproses data gedung.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
              child: Text(isEdit ? 'Simpan' : 'Tambah'),
            ),
          ],
        );
        },
      ),
    );
  }

  void _showDeleteBuildingDialog(BuildContext context, FacilityRepository repo, String buildingName) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Gedung?'),
        content: Text('Apakah kamu yakin ingin menghapus "$buildingName" dari daftar master gedung resmi?'),
        actions: [
          TextButton(
            onPressed: () {
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
            },
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.urgentRed),
            onPressed: () {
              final ok = repo.deleteBuilding(buildingName);
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok
                      ? 'Gedung "$buildingName" berhasil dihapus.'
                      : 'Gagal menghapus. Minimal harus ada 1 gedung terdaftar.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showAddOrEditCategoryDialog(BuildContext context, FacilityRepository repo, [FacilityCategory? existingCategory]) {
    final isEdit = existingCategory != null;
    IconData selectedIcon = existingCategory?.icon ?? Icons.build_circle_outlined;
    final formKey = GlobalKey<FormState>();

    final availableIcons = <IconData>[
      Icons.ac_unit,
      Icons.wifi,
      Icons.lightbulb_outline,
      Icons.videocam_outlined,
      Icons.chair_outlined,
      Icons.water_drop_outlined,
      Icons.door_front_door_outlined,
      Icons.cleaning_services_outlined,
      Icons.electrical_services_rounded,
      Icons.laptop_chromebook_rounded,
      Icons.desk_rounded,
      Icons.elevator_rounded,
    ];

    showDialog(
      context: context,
      builder: (dialogCtx) => DialogControllerScope(
        initialTexts: [existingCategory?.name ?? ''],
        builder: (_, controllers) {
          final controller = controllers[0];
          return StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isEdit ? 'Edit Kategori Fasilitas' : 'Tambah Kategori Fasilitas'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kategori',
                      hintText: 'Contoh: Lift & Eskalator',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama kategori wajib diisi';
                      }
                      final clean = val.trim();
                      final isDuplicate = repo.categories.any(
                        (c) => (!isEdit || c.id != existingCategory.id) &&
                            c.name.toLowerCase() == clean.toLowerCase(),
                      );
                      if (isDuplicate) {
                        return 'Kategori dengan nama ini sudah ada';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text('Pilih Icon Kategori:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableIcons.map((ic) {
                      final isSelected = selectedIcon == ic;
                      return InkWell(
                        onTap: () => setDialogState(() => selectedIcon = ic),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.primaryContainer : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? AppTheme.primary : AppTheme.border,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(ic, size: 20, color: isSelected ? AppTheme.primaryDark : AppTheme.textSecondary),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryDark),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  final newName = controller.text.trim();
                  bool ok = false;
                  if (isEdit) {
                    ok = repo.updateCategory(
                      id: existingCategory.id,
                      newName: newName,
                      newIcon: selectedIcon,
                    );
                  } else {
                    ok = repo.addCategory(name: newName, icon: selectedIcon);
                  }
                  if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? (isEdit ? 'Kategori berhasil diperbarui!' : 'Kategori baru berhasil ditambahkan!')
                          : 'Gagal memproses data kategori.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
                child: Text(isEdit ? 'Simpan' : 'Tambah'),
              ),
            ],
          ),
        );
        },
      ),
    );
  }

  void _showDeleteCategoryDialog(BuildContext context, FacilityRepository repo, FacilityCategory category) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Kategori?'),
        content: Text('Apakah kamu yakin ingin menghapus kategori "${category.name}"?'),
        actions: [
          TextButton(
            onPressed: () {
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
            },
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.urgentRed),
            onPressed: () {
              final ok = repo.deleteCategory(category.id);
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok
                      ? 'Kategori "${category.name}" berhasil dihapus.'
                      : 'Gagal menghapus. Minimal harus ada 1 kategori terdaftar.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRepo = repository ?? FacilityRepository();

    return ListenableBuilder(
      listenable: effectiveRepo,
      builder: (context, _) {
        final bldgs = effectiveRepo.buildings;
        final cats = effectiveRepo.categories;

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
                  child: const Icon(Icons.domain_rounded, color: AppTheme.primaryDark, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Master Data Kampus UM',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        'Biro Sarana & Prasarana Universitas Mulia',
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
              // Section 1: Gedung Kampus
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${bldgs.length} Gedung Resmi Universitas Mulia',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Ruangan dan area diinput secara fleksibel oleh pelapor.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryDark,
                      backgroundColor: AppTheme.primaryContainer.withValues(alpha: 0.5),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.add_business_rounded, size: 16),
                    label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: () => _showAddOrEditBuildingDialog(context, effectiveRepo),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              ...bldgs.asMap().entries.map((entry) {
                final index = entry.key + 1;
                final bldg = entry.value;
                final bldgCount = effectiveRepo.reports.where((r) => r.building == bldg).length;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.mintAccent),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$index',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primaryDark, fontSize: 14),
                      ),
                    ),
                    title: Text(bldg, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                    subtitle: Text('$bldgCount laporan tercatat', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.primary),
                          tooltip: 'Edit Gedung',
                          onPressed: () => _showAddOrEditBuildingDialog(context, effectiveRepo, bldg),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.urgentRed),
                          tooltip: 'Hapus Gedung',
                          onPressed: () => _showDeleteBuildingDialog(context, effectiveRepo, bldg),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),

              // Section 2: Kategori Fasilitas
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kategori Fasilitas Kampus',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryDark,
                      backgroundColor: AppTheme.primaryContainer.withValues(alpha: 0.5),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                    label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: () => _showAddOrEditCategoryDialog(context, effectiveRepo),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              ...cats.map((cat) {
                final count = effectiveRepo.reports.where((r) => r.categoryId == cat.id).length;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(cat.icon, color: AppTheme.primaryDark, size: 20),
                    ),
                    title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary)),
                    subtitle: Text('$count laporan tercatat', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.primary),
                          tooltip: 'Edit Kategori',
                          onPressed: () => _showAddOrEditCategoryDialog(context, effectiveRepo, cat),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.urgentRed),
                          tooltip: 'Hapus Kategori',
                          onPressed: () => _showDeleteCategoryDialog(context, effectiveRepo, cat),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
    },
  );
}
}
