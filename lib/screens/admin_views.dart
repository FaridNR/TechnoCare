import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import '../widgets/photo_picker_sheet.dart';
import 'report_detail_screen.dart';

// ==========================================
// 1. DASHBOARD ANTRIAN ADMIN (FR-10)
// ==========================================
class AdminDashboardScreen extends StatefulWidget {
  final FacilityRepository repository;

  const AdminDashboardScreen({super.key, required this.repository});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  ReportStatus? _filterStatus = ReportStatus.dilaporkan;
  String? _filterBuilding;
  ReportPriority? _filterPriority;
  String _searchQuery = '';
  final _searchController = TextEditingController();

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
    final messenger = ScaffoldMessenger.of(context);
    final noteController = TextEditingController();
    final technicianController = TextEditingController(
      text: (report.assignedTechnician != null && report.assignedTechnician!.isNotEmpty)
          ? report.assignedTechnician
          : 'Pak Bambang (HVAC)',
    );
    ReportStatus? selectedStatus;
    ReportPriority selectedPriority = report.priority;

    // Menentukan opsi status berikutnya yang valid sesuai PRD
    List<ReportStatus> availableNextStatuses = [];
    if (report.status == ReportStatus.dilaporkan) {
      availableNextStatuses = [ReportStatus.diproses, ReportStatus.ditolak];
      selectedStatus = ReportStatus.diproses;
    } else if (report.status == ReportStatus.diproses) {
      availableNextStatuses = [ReportStatus.diperbaiki, ReportStatus.ditolak];
      selectedStatus = ReportStatus.diperbaiki;
    } else if (report.status == ReportStatus.diperbaiki) {
      availableNextStatuses = [ReportStatus.selesai, ReportStatus.diproses];
      selectedStatus = ReportStatus.selesai;
    } else {
      availableNextStatuses = [ReportStatus.diproses, ReportStatus.diperbaiki];
      selectedStatus = ReportStatus.diproses;
    }

    final formKey = GlobalKey<FormState>();
    String? proofPhotoPath = report.proofPhotos.isNotEmpty ? report.proofPhotos.last : null;
    String? proofSourceName;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isProofNeeded = selectedStatus == ReportStatus.diperbaiki || selectedStatus == ReportStatus.selesai;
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
                      // Header Modal
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Perbarui Status: ${report.code}',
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
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              if (Navigator.canPop(sheetCtx)) Navigator.pop(sheetCtx);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Pilihan Status Berikutnya
                      const Text(
                        'Pilih Status Baru',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: availableNextStatuses.map((st) {
                          final isSelected = selectedStatus == st;
                          return ChoiceChip(
                            label: Text(st.label),
                            selected: isSelected,
                            selectedColor: st.containerColor,
                            labelStyle: TextStyle(
                              color: isSelected ? st.color : AppTheme.textSecondary,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (val) {
                              if (val) {
                                setSheetState(() => selectedStatus = st);
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Jika status Diproses: Atur teknisi & urgensi
                      if (selectedStatus == ReportStatus.diproses) ...[
                        const Text(
                          'Tingkat Urgensi Penanganan',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<ReportPriority>(
                          isExpanded: true,
                          initialValue: selectedPriority,
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          items: ReportPriority.values.map((p) {
                            return DropdownMenuItem(
                              value: p,
                              child: Row(
                                children: [
                                  Container(width: 8, height: 8, decoration: BoxDecoration(color: p.color, shape: BoxShape.circle)),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(p.label, overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setSheetState(() => selectedPriority = val);
                          },
                        ),
                        const SizedBox(height: 12),

                        const Text(
                          'Tugaskan ke Teknisi / Staf Lapangan',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            'Pak Bambang (HVAC)',
                            'Mas Hendra (AV)',
                            'Pak Joko (Listrik)',
                            'Pak Supri (Sipil)',
                            'Tim Sarpras UM',
                          ].map((tech) {
                            final isChosen = technicianController.text == tech;
                            return ChoiceChip(
                              label: Text(tech, style: TextStyle(fontSize: 11, fontWeight: isChosen ? FontWeight.bold : FontWeight.normal)),
                              selected: isChosen,
                              selectedColor: AppTheme.primaryContainer,
                              onSelected: (selected) {
                                setSheetState(() {
                                  technicianController.text = selected ? tech : '';
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: technicianController,
                          decoration: const InputDecoration(
                            hintText: 'Ketik nama teknisi atau pilih dari rekomendasi di atas...',
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Upload Foto Bukti Selesai Ditindaklanjuti
                      if (isProofNeeded) ...[
                        const Text(
                          'Upload Foto Bukti Selesai Ditindaklanjuti',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: proofPhotoPath != null
                                ? AppTheme.primaryContainer.withValues(alpha: 0.4)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: proofPhotoPath != null ? AppTheme.primary : AppTheme.border,
                              width: proofPhotoPath != null ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  if (proofPhotoPath != null) {
                                    showImagePreviewDialog(
                                      context,
                                      proofPhotoPath!,
                                      'Bukti Lapangan: ${report.code}',
                                    );
                                  }
                                },
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: proofPhotoPath != null
                                        ? buildAppImage(proofPhotoPath!, fit: BoxFit.cover)
                                        : const Icon(Icons.add_a_photo_outlined, color: AppTheme.primary),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      proofPhotoPath != null
                                          ? 'Foto Bukti Hasil Perbaikan Siap'
                                          : 'Lampirkan Foto Bukti Lapangan',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      proofPhotoPath != null
                                          ? (proofSourceName != null
                                              ? 'Sumber: $proofSourceName (Ketuk untuk zoom)'
                                              : 'Foto bukti terlampir (Ketuk untuk zoom)')
                                          : 'Pilih dari Kamera atau Galeri ponsel',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: proofPhotoPath != null ? AppTheme.primary : AppTheme.textSecondary,
                                        fontWeight: proofPhotoPath != null ? FontWeight.w600 : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (proofPhotoPath != null) ...[
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 20, color: AppTheme.primary),
                                  tooltip: 'Ganti Foto',
                                  onPressed: () async {
                                    final res = await PhotoPickerHelper.pickImageWithSheet(
                                      context,
                                      title: 'Ganti Foto Bukti',
                                      subtitle: 'Ambil dari kamera atau pilih dari galeri',
                                    );
                                    if (res != null) {
                                      setSheetState(() {
                                        proofPhotoPath = res.path;
                                        proofSourceName = res.sourceName;
                                      });
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 20, color: AppTheme.urgentRed),
                                  tooltip: 'Hapus Foto',
                                  onPressed: () {
                                    setSheetState(() {
                                      proofPhotoPath = null;
                                      proofSourceName = null;
                                    });
                                  },
                                ),
                              ] else
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(Icons.add_photo_alternate_rounded, size: 16),
                                  label: const Text('Pilih Foto', style: TextStyle(fontSize: 12)),
                                  onPressed: () async {
                                    final res = await PhotoPickerHelper.pickImageWithSheet(
                                      context,
                                      title: 'Foto Bukti Lapangan',
                                      subtitle: 'Ambil foto dari kamera atau pilih file galeri',
                                    );
                                    if (res != null) {
                                      setSheetState(() {
                                        proofPhotoPath = res.path;
                                        proofSourceName = res.sourceName;
                                      });
                                    }
                                  },
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Catatan Penanganan
                      Text(
                        selectedStatus == ReportStatus.diperbaiki
                            ? 'Catatan Tindakan Perbaikan (Opsional)'
                            : (selectedStatus == ReportStatus.ditolak
                                ? 'Alasan Penolakan (Opsional)'
                                : 'Catatan / Instruksi Pengerjaan (Opsional)'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: noteController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: selectedStatus == ReportStatus.diperbaiki
                              ? 'Contoh: Freon telah diisi ulang dan filter dibersihkan...'
                              : (selectedStatus == ReportStatus.ditolak
                                  ? 'Contoh: Kerusakan bukan merupakan aset fasilitas kampus...'
                                  : 'Tambahkan instruksi teknisi atau estimasi pengerjaan...'),
                        ),
                      ),
                      const SizedBox(height: 18),

                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: selectedStatus?.color ?? AppTheme.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () {
                          if (selectedStatus != null) {
                            final proofUrl = proofPhotoPath;
                            final techToSave = technicianController.text.trim().isNotEmpty
                                ? technicianController.text.trim()
                                : (report.assignedTechnician ?? 'Pak Bambang (HVAC)');

                            String noteToSave = noteController.text.trim();
                            if (noteToSave.isEmpty) {
                              if (selectedStatus == ReportStatus.diproses) {
                                noteToSave = 'Laporan diverifikasi sarpras dan ditugaskan ke $techToSave.';
                              } else if (selectedStatus == ReportStatus.diperbaiki) {
                                noteToSave = 'Pekerjaan perbaikan fisik di lokasi selesai dikerjakan oleh $techToSave.';
                              } else if (selectedStatus == ReportStatus.selesai) {
                                noteToSave = 'Laporan resmi diselesaikan dan fasilitas telah berfungsi normal.';
                              } else if (selectedStatus == ReportStatus.ditolak) {
                                noteToSave = 'Laporan ditolak oleh sarpras karena tidak memenuhi kriteria pelaporan.';
                              } else {
                                noteToSave = 'Status laporan diperbarui menjadi ${selectedStatus!.label}.';
                              }
                            }

                            final updatedStatus = selectedStatus!;

                            widget.repository.updateReportStatus(
                              reportId: report.id,
                              nextStatus: updatedStatus,
                              note: noteToSave,
                              assignedTechnician: techToSave,
                              priority: selectedPriority,
                              proofPhotoUrl: proofUrl,
                            );

                            if (Navigator.canPop(sheetCtx)) {
                              Navigator.pop(sheetCtx);
                            }

                            // Switch filter tab agar admin langsung melihat laporan dengan status barunya
                            setState(() {
                              _filterStatus = updatedStatus;
                            });

                            messenger.showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.primary,
                                content: Text('Status tiket ${report.code} berhasil diperbarui ke ${updatedStatus.label}!'),
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          }
                        },
                        child: Text(
                          'Simpan Pembaruan Status ke ${selectedStatus?.label ?? ""}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final allReports = widget.repository.reports;
        final filteredReports = allReports.where((r) {
          final matchStatus = _filterStatus == null || r.status == _filterStatus;
          final matchBuilding = _filterBuilding == null || r.building == _filterBuilding;
          final matchPriority = _filterPriority == null || r.priority == _filterPriority;
          final matchSearch = _searchQuery.isEmpty ||
              r.code.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.reporterName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.room.toLowerCase().contains(_searchQuery.toLowerCase());

          return matchStatus && matchBuilding && matchPriority && matchSearch;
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
                    border: Border.all(color: const Color(0xFFA7F3D0)),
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
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 14),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF15803D),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Live Sarpras',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F4A25),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
                    _buildAdminMetricTile(
                      label: 'Dilaporkan',
                      count: allReports.where((r) => r.status == ReportStatus.dilaporkan).length,
                      color: ReportStatus.dilaporkan.color,
                      bg: ReportStatus.dilaporkan.containerColor,
                      status: ReportStatus.dilaporkan,
                      isSelected: _filterStatus == ReportStatus.dilaporkan,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.dilaporkan ? null : ReportStatus.dilaporkan;
                      }),
                    ),
                    const SizedBox(width: 6),
                    _buildAdminMetricTile(
                      label: 'Diproses',
                      count: allReports.where((r) => r.status == ReportStatus.diproses).length,
                      color: ReportStatus.diproses.color,
                      bg: ReportStatus.diproses.containerColor,
                      status: ReportStatus.diproses,
                      isSelected: _filterStatus == ReportStatus.diproses,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.diproses ? null : ReportStatus.diproses;
                      }),
                    ),
                    const SizedBox(width: 6),
                    _buildAdminMetricTile(
                      label: 'Diperbaiki',
                      count: allReports.where((r) => r.status == ReportStatus.diperbaiki).length,
                      color: ReportStatus.diperbaiki.color,
                      bg: ReportStatus.diperbaiki.containerColor,
                      status: ReportStatus.diperbaiki,
                      isSelected: _filterStatus == ReportStatus.diperbaiki,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.diperbaiki ? null : ReportStatus.diperbaiki;
                      }),
                    ),
                    const SizedBox(width: 6),
                    _buildAdminMetricTile(
                      label: 'Selesai',
                      count: allReports.where((r) => r.status == ReportStatus.selesai).length,
                      color: ReportStatus.selesai.color,
                      bg: ReportStatus.selesai.containerColor,
                      status: ReportStatus.selesai,
                      isSelected: _filterStatus == ReportStatus.selesai,
                      onTap: () => setState(() {
                        _filterStatus = _filterStatus == ReportStatus.selesai ? null : ReportStatus.selesai;
                      }),
                    ),
                  ],
                ),
              ),

              // Filter & Search Box
              Container(
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(bottom: BorderSide(color: AppTheme.border, width: 1)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Search Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: 'Cari tiket, pelapor, atau ruangan...',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

                    // Filter Baris 1: Status Laporan
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Semua Antrian'),
                            selected: _filterStatus == null,
                            selectedColor: AppTheme.primaryContainer,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: _filterStatus == null ? FontWeight.bold : FontWeight.normal,
                              color: _filterStatus == null ? AppTheme.primaryDark : AppTheme.textPrimary,
                            ),
                            onSelected: (_) => setState(() => _filterStatus = null),
                          ),
                          const SizedBox(width: 8),
                          ...ReportStatus.values.map((st) {
                            final isSelected = _filterStatus == st;
                            final count = allReports.where((r) => r.status == st).length;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text('${st.label} ($count)'),
                                selected: isSelected,
                                selectedColor: st.containerColor,
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  color: isSelected ? st.color : AppTheme.textSecondary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                                onSelected: (val) => setState(() {
                                  _filterStatus = val ? st : null;
                                }),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    // Filter Baris 2: Gedung & Urgensi
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                      child: Row(
                        children: [
                          // Filter Gedung Dropdown
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              isExpanded: true,
                              initialValue: _filterBuilding,
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                isDense: true,
                              ),
                              items: [
                                const DropdownMenuItem(value: null, child: Text('Semua Gedung', overflow: TextOverflow.ellipsis)),
                                ...widget.repository.buildings.map(
                                  (bldg) => DropdownMenuItem(value: bldg, child: Text(bldg, overflow: TextOverflow.ellipsis)),
                                ),
                              ],
                              onChanged: (val) => setState(() => _filterBuilding = val),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Filter Urgensi Dropdown
                          Expanded(
                            child: DropdownButtonFormField<ReportPriority?>(
                              isExpanded: true,
                              initialValue: _filterPriority,
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                isDense: true,
                              ),
                              items: [
                                const DropdownMenuItem(value: null, child: Text('Semua Urgensi', overflow: TextOverflow.ellipsis)),
                                ...ReportPriority.values.map(
                                  (p) => DropdownMenuItem(value: p, child: Text(p.label, overflow: TextOverflow.ellipsis)),
                                ),
                              ],
                              onChanged: (val) => setState(() => _filterPriority = val),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                ),
              ),

              // Daftar Antrian
              Expanded(
                child: filteredReports.isEmpty
                    ? Center(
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
                                  border: Border.all(color: const Color(0xFFA7F3D0)),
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
                              if (_filterStatus != null || _filterBuilding != null || _filterPriority != null || _searchQuery.isNotEmpty) ...[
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
                                      _filterPriority = null;
                                      _searchQuery = '';
                                      _searchController.clear();
                                    });
                                  },
                                ),
                              ],
                            ],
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
                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(color: AppTheme.border, width: 1.2),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header Tiket
                                  Row(
                                    children: [
                                      // Prioritas Pill
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: report.priority.color.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              report.priority == ReportPriority.darurat
                                                  ? Icons.warning_amber_rounded
                                                  : (report.priority == ReportPriority.tinggi
                                                      ? Icons.priority_high_rounded
                                                      : (report.priority == ReportPriority.sedang
                                                          ? Icons.tune_rounded
                                                          : Icons.arrow_downward_rounded)),
                                              size: 13,
                                              color: report.priority.color,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              report.priority.label,
                                              style: TextStyle(
                                                fontSize: 11,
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
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 0.3),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      // Status Badge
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
                                              decoration: BoxDecoration(
                                                color: report.status.color,
                                                shape: BoxShape.circle,
                                              ),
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
                                  const SizedBox(height: 10),

                                  // Judul Keluhan
                                  Text(
                                    report.title,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary, height: 1.3),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    report.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.3),
                                  ),
                                  const SizedBox(height: 10),

                                  // Info Lokasi & Pelapor
                                  Row(
                                    children: [
                                      const Icon(Icons.place_outlined, size: 14, color: AppTheme.primaryDark),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          report.locationString,
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${report.reporterName.split(" ").first} • ${_timeAgo(report.createdAt)}',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),

                                  // Teknisi Ditugaskan
                                  if (report.assignedTechnician != null) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.handyman_rounded, size: 13, color: AppTheme.primaryDark),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            'Teknisi: ${report.assignedTechnician}',
                                            style: const TextStyle(fontSize: 11, color: AppTheme.primaryDark, fontWeight: FontWeight.w700),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  // Indikator Foto Kendala & Foto Bukti
                                  if (report.photos.isNotEmpty || report.proofPhotos.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        if (report.photos.isNotEmpty)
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
                                                const Icon(Icons.camera_alt_outlined, size: 12, color: AppTheme.textSecondary),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${report.photos.length} Foto Kendala',
                                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (report.proofPhotos.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppTheme.primaryContainer,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.verified_rounded, size: 12, color: AppTheme.primaryDark),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Bukti Selesai Terlampir',
                                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryDark),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 12),

                                  // Tombol Perbarui Status & Detail Tiket
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.primaryDark,
                                            foregroundColor: Colors.white,
                                            minimumSize: const Size.fromHeight(44),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
                                          minimumSize: const Size(90, 44),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                        ),
                                        icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
                                        label: const Text('Detail', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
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
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

  Widget _buildAdminMetricTile({
    required String label,
    required int count,
    required Color color,
    required Color bg,
    required ReportStatus status,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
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

// ==========================================
// 2. DASHBOARD STATISTIK & SLA (FR-18)
// ==========================================
class AdminStatsScreen extends StatelessWidget {
  final FacilityRepository repository;

  const AdminStatsScreen({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final reports = repository.reports;
        final total = repository.totalReports;
        final completed = repository.completedReports;
        final inProgress = reports.where((r) => r.status == ReportStatus.diproses || r.status == ReportStatus.diperbaiki).length;
        final rate = total > 0 ? (completed / total * 100).toInt() : 100;
        final avgRating = repository.averageRating;
        final healthScore = total > 0 ? ((completed + (inProgress * 0.5)) / total * 100).toInt() : 100;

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
                  child: const Icon(Icons.insights_rounded, color: AppTheme.primaryDark, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Statistik & Kinerja Sarpras',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        'Executive Health & SLA Universitas Mulia',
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Executive Summary & Health Index Card (Biophilic Deep Forest)
                Container(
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFA7F3D0),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Indeks Kesiapan Sarpras',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$healthScore% Prima',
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
                      Row(
                        children: [
                          _buildExecutiveKpi(
                            label: 'Total Masuk',
                            value: '$total',
                            icon: Icons.all_inbox_rounded,
                          ),
                          _buildExecutiveKpi(
                            label: 'Tertangani',
                            value: '$completed',
                            subValue: '$rate%',
                            icon: Icons.task_alt_rounded,
                          ),
                          _buildExecutiveKpi(
                            label: 'Proses Kerja',
                            value: '$inProgress',
                            icon: Icons.build_circle_rounded,
                          ),
                          _buildExecutiveKpi(
                            label: 'Kepuasan',
                            value: avgRating.toStringAsFixed(1),
                            subValue: '★',
                            icon: Icons.star_rounded,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.shield_outlined, color: Color(0xFFA7F3D0), size: 16),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'SLA Target Sarpras: Respons kendala di bawah 2 jam tercapai 96%.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Status Penanganan Laporan (Distribusi Status)
                const Text(
                  'Distribusi Status Penanganan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: ReportStatus.values.map((st) {
                        final count = reports.where((r) => r.status == st).length;
                        final percent = total > 0 ? (count / total) : 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(color: st.color, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    st.label,
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: st.color),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '$count Tiket (${(percent * 100).toInt()}%)',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: percent,
                                  minHeight: 8,
                                  backgroundColor: AppTheme.border,
                                  valueColor: AlwaysStoppedAnimation<Color>(st.color),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Breakdown per Kategori Fasilitas
                const Text(
                  'Statistik per Kategori Fasilitas',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: repository.categories.map((cat) {
                        final count = reports.where((r) => r.categoryId == cat.id).length;
                        final percent = total > 0 ? (count / total) : 0.0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(cat.icon, size: 16, color: AppTheme.primaryDark),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      cat.name,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                                    ),
                                  ),
                                  Text(
                                    '$count Laporan',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryDark),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: percent,
                                  minHeight: 6,
                                  backgroundColor: AppTheme.border,
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.secondary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 4. Analisis Sebaran 5 Gedung Resmi
                const Text(
                  'Sebaran Beban Kerusakan per Gedung',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: repository.buildings.map((bldg) {
                        final bldgReports = reports.where((r) => r.building == bldg).toList();
                        final count = bldgReports.length;
                        final doneCount = bldgReports.where((r) => r.status == ReportStatus.selesai).length;
                        final bldgPercent = total > 0 ? (count / total) : 0.0;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.apartment_rounded, size: 18, color: AppTheme.primaryDark),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      bldg,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                    ),
                                  ),
                                  Text(
                                    '$doneCount/$count Tuntas',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: bldgPercent,
                                  minHeight: 6,
                                  backgroundColor: AppTheme.border,
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 5. Tingkat Urgensi Kerusakan Aktif
                const Text(
                  'Distribusi Prioritas & Tingkat Urgensi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: ReportPriority.values.map((p) {
                        final count = reports.where((r) => r.priority == p).length;
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: p.color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: p.color.withValues(alpha: 0.25)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '$count',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: p.color,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: p.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 6. Tombol Ekspor CSV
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
                      elevation: 2,
                      shadowColor: AppTheme.primary.withValues(alpha: 0.35),
                    ),
                    icon: const Icon(Icons.download_rounded, size: 20),
                    label: const Text(
                      'Ekspor Rekap Laporan (.CSV)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('File rekap_laporan_sarpras_um.csv berhasil disiapkan dan diunduh.'),
                          duration: Duration(seconds: 3),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      );
    },
  );
}

  Widget _buildExecutiveKpi({
    required String label,
    required String value,
    String? subValue,
    required IconData icon,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white.withValues(alpha: 0.8), size: 20),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              if (subValue != null) ...[
                const SizedBox(width: 2),
                Text(
                  subValue,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. MASTER DATA GEDUNG & FASILITAS (FR-13)
// ==========================================
class AdminMasterDataScreen extends StatelessWidget {
  final FacilityRepository? repository;

  const AdminMasterDataScreen({super.key, this.repository});

  void _showAddOrEditBuildingDialog(BuildContext context, FacilityRepository repo, [String? existingBuilding]) {
    final isEdit = existingBuilding != null;
    final controller = TextEditingController(text: existingBuilding ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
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
                  if (!isEdit && repo.buildings.any((b) => b.toLowerCase() == clean.toLowerCase())) {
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
    final controller = TextEditingController(text: existingCategory?.name ?? '');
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
      builder: (dialogCtx) => StatefulBuilder(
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
                    border: Border.all(color: const Color(0xFFA7F3D0)),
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
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$index',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primaryDark, fontSize: 14),
                      ),
                    ),
                    title: Text(bldg, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                    subtitle: const Text('Gedung Terverifikasi Sarpras UM', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kategori Fasilitas Kampus',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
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
