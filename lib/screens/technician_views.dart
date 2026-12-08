import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_ticket_card.dart';
import 'admin_views.dart';
import 'report_detail_screen.dart';

/// Modal bottom sheet bagi Teknisi untuk mengambil tugas dan mencatat nama penanggung jawab perbaikan.
Future<void> showTechnicianClaimSheet({
  required BuildContext context,
  required FacilityRepository repository,
  required FacilityReport report,
  VoidCallback? onClaimed,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final formKey = GlobalKey<FormState>();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return DialogControllerScope(
        initialTexts: [report.assignedTechnician ?? '', ''],
        builder: (_, controllers) {
          final techNameController = controllers[0];
          final noteController = controllers[1];
          return Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ambil Tugas: ${report.code}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '${report.building} - ${report.room}',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        if (Navigator.canPop(sheetCtx)) Navigator.pop(sheetCtx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF93C5FD)),
                  ),
                  child: const Text(
                    'Cantumkan nama teknisi pelaksana yang menangani perbaikan agar tanggung jawab jelas dan transparan.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF1E3A8A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Nama Teknisi yang Memperbaiki',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: techNameController,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    hintText: 'Masukkan nama teknisi...',
                    counterText: '',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  validator: (val) =>
                      (val == null || val.trim().isEmpty) ? 'Nama teknisi wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Catatan Awal Penanganan',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: noteController,
                  maxLines: 3,
                  maxLength: 1500,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Menuju ruang terkait untuk memeriksa kerusakan dan suku cadang...',
                  ),
                  validator: (val) =>
                      (val == null || val.trim().isEmpty) ? 'Catatan penanganan wajib diisi' : null,
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.handyman_rounded, size: 18),
                  label: const Text(
                    'Konfirmasi Ambil Tugas',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    final claimedName = techNameController.text.trim();
                    final ok = repository.claimReportByTechnician(
                      reportId: report.id,
                      technicianName: claimedName,
                      note: noteController.text.trim(),
                    );
                    if (Navigator.canPop(sheetCtx)) Navigator.pop(sheetCtx);
                    messenger.removeCurrentSnackBar();
                    if (ok) {
                      onClaimed?.call();
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: AppTheme.primary,
                          content: Text(
                            'Tugas ${report.code} diambil oleh $claimedName.',
                          ),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    } else {
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: AppTheme.urgentRed,
                          content: Text(
                            'Tugas ${report.code} tidak bisa diambil karena statusnya sudah berubah.',
                          ),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
        },
      );
    },
  );
}

/// Dashboard laporan untuk role Teknisi yang menyerupai Admin, dimulai dari status Diproses.
class TechnicianDashboardScreen extends StatefulWidget {
  final FacilityRepository repository;

  const TechnicianDashboardScreen({super.key, required this.repository});

  @override
  State<TechnicianDashboardScreen> createState() => _TechnicianDashboardScreenState();
}

class _TechnicianDashboardScreenState extends State<TechnicianDashboardScreen> {
  ReportStatus? _filterStatus = ReportStatus.diproses;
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

  bool _isUnclaimed(FacilityReport r) =>
      r.status == ReportStatus.diproses &&
      (r.assignedTechnician == null || r.assignedTechnician!.trim().isEmpty);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final techUser = widget.repository.currentUser;
        final techReports = widget.repository.reports.where((r) {
          return r.status == ReportStatus.diproses ||
              r.status == ReportStatus.diperbaiki ||
              r.status == ReportStatus.selesai;
        }).toList();

        final filteredReports = techReports.where((r) {
          final matchStatus = _filterStatus == null || r.status == _filterStatus;
          final matchBuilding = _filterBuilding == null || r.building == _filterBuilding;
          final q = _searchQuery.toLowerCase();
          final matchSearch = q.isEmpty ||
              r.code.toLowerCase().contains(q) ||
              r.title.toLowerCase().contains(q) ||
              r.reporterName.toLowerCase().contains(q) ||
              r.room.toLowerCase().contains(q) ||
              (r.assignedTechnician != null && r.assignedTechnician!.toLowerCase().contains(q));
          return matchStatus && matchBuilding && matchSearch;
        }).toList();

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
                  child: const Icon(Icons.engineering_rounded, color: AppTheme.primaryDark, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tugas Perbaikan Teknisi',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        '${techUser?.name ?? "Teknisi Sarpras"} • Tim Teknisi UM',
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
                // Metric Summary Strip mulai dari Diproses (menyerupai dashboard Admin)
                Container(
                  color: AppTheme.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      ReportStatusMetricTile(
                        label: 'Diproses',
                        count: techReports.where((r) => r.status == ReportStatus.diproses).length,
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
                        count: techReports.where((r) => r.status == ReportStatus.diperbaiki).length,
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
                        count: techReports.where((r) => r.status == ReportStatus.selesai).length,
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

                // Filter & Search Bar seragam dengan Admin
                Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(bottom: BorderSide(color: AppTheme.border, width: 1)),
                  ),
                  child: ExpandableReportFilterBar(
                    availableStatuses: const [
                      ReportStatus.diproses,
                      ReportStatus.diperbaiki,
                      ReportStatus.selesai,
                    ],
                    buildings: widget.repository.buildings,
                    selectedStatus: _filterStatus,
                    selectedBuilding: _filterBuilding,
                    searchQuery: _searchQuery,
                    searchController: _searchController,
                    searchHint: 'Cari tiket, ruangan, atau teknisi...',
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

                // Daftar Tiket Teknisi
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
                                  child: const Icon(
                                    Icons.handyman_outlined,
                                    size: 32,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Tidak Ada Tiket di Antrian Ini',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Semua tugas dengan filter ini sudah ditangani atau belum ada tiket masuk.',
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

                            final needsClaim = _isUnclaimed(report);
                            final isClosedForTech = report.status == ReportStatus.selesai;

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
                              footerActions: isClosedForTech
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
                                          report.isWaitingStudentConfirmation
                                              ? 'Lihat Detail (Menunggu Konfirmasi)'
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
                                            icon: Icon(
                                              needsClaim
                                                  ? Icons.handyman_rounded
                                                  : Icons.edit_note_rounded,
                                              size: 18,
                                            ),
                                            label: Text(
                                              needsClaim ? 'Ambil Tugas' : 'Perbarui Status',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                            ),
                                            onPressed: () {
                                              if (needsClaim) {
                                                showTechnicianClaimSheet(
                                                  context: context,
                                                  repository: widget.repository,
                                                  report: report,
                                                );
                                              } else {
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
                                            },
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
