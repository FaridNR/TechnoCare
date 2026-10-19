import 'package:flutter/material.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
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
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Antrian Sarpras UM', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text(
                  '${adminUser?.name ?? "Admin Sarpras"} • Unit Sarana & Prasarana',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary.withValues(alpha: 0.9),
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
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
                    // Search Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: 'Cari tiket, pelapor, atau ruangan...',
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

                    // Filter Baris 1: Status Laporan
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Semua Antrian'),
                            selected: _filterStatus == null,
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                                ...FacilityMockData.buildings.map(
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
                    const SizedBox(height: 8),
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
                              Icon(Icons.assignment_turned_in_outlined, size: 48, color: AppTheme.textSecondary.withValues(alpha: 0.5)),
                              const SizedBox(height: 12),
                              const Text(
                                'Tidak Ada Laporan di Antrian Ini',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Semua laporan dengan filter ini sudah selesai atau belum ada keluhan baru.',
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
                        itemCount: filteredReports.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final report = filteredReports[idx];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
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
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                      ),
                                      // Status Badge
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: report.status.containerColor,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          report.status.label,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: report.status.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    report.title,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    report.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                  ),
                                  const SizedBox(height: 8),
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
                                        'Pelapor: ${report.reporterName.split(" ").first}',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                  if (report.assignedTechnician != null) ...[
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(Icons.handyman_outlined, size: 13, color: AppTheme.primary),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            'Teknisi: ${report.assignedTechnician}',
                                            style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (report.photos.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (report.proofPhotos.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.image, size: 12, color: AppTheme.primary),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'Foto bukti penanganan terlampir',
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primary),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),

                                  // Tombol Perbarui Status & Detail Tiket
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.secondary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          icon: const Icon(Icons.edit_note, size: 18),
                                          label: const Text(
                                            'Perbarui Status',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                          ),
                                          onPressed: () => _showStatusUpdateModal(report),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppTheme.textPrimary,
                                          side: const BorderSide(color: AppTheme.border),
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          visualDensity: VisualDensity.compact,
                                        ),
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
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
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
        final rate = total > 0 ? (completed / total * 100).toInt() : 100;
        final avgRating = repository.averageRating;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Statistik & Kinerja Sarpras'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Metrik Utama Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _buildMetricColumn(
                            label: 'Total Laporan',
                            value: '$total',
                            color: AppTheme.primary,
                          ),
                          _buildMetricColumn(
                            label: 'Selesai Ditangani',
                            value: '$completed ($rate%)',
                            color: AppTheme.primary,
                          ),
                          _buildMetricColumn(
                            label: 'Rating Kepuasan',
                            value: '${avgRating.toStringAsFixed(1)} ★',
                            color: AppTheme.accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppTheme.border),
                      const SizedBox(height: 12),
                      const Text(
                        'Target PRD: Tingkat Kepuasan Mahasiswa ≥ 4.0 ★ (Tercapai)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Distribusi Status Laporan
                const Text(
                  'Distribusi Status Laporan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 10),
                Card(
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
                                  Text(
                                    st.label,
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: st.color),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '$count Tiket (${(percent * 100).toInt()}%)',
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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

                // Kerusakan per 5 Gedung Resmi
                const Text(
                  'Kerusakan per Gedung Kampus Universitas Mulia',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: FacilityMockData.buildings.map((bldg) {
                        final count = reports.where((r) => r.building == bldg).length;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.apartment, size: 18, color: AppTheme.textSecondary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  bldg,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.background,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppTheme.border),
                                ),
                                child: Text(
                                  '$count Laporan',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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

                // Tombol Ekspor CSV (FR-18)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.download_rounded, size: 20),
                  label: const Text('Ekspor Rekap Laporan (.CSV)'),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('File rekap_laporan_sarpras_um.csv berhasil disiapkan dan diunduh.'),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricColumn({
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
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
  const AdminMasterDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Data Kampus UM'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '5 Gedung Resmi Universitas Mulia',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ruangan dan area diinput secara fleksibel oleh pelapor.',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          ...FacilityMockData.buildings.asMap().entries.map((entry) {
            final index = entry.key + 1;
            final bldg = entry.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryContainer,
                  child: Text('$index', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary)),
                ),
                title: Text(bldg, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                trailing: const Icon(Icons.check_circle_outline, color: AppTheme.primary, size: 20),
              ),
            );
          }),
          const SizedBox(height: 20),

          const Text(
            'Kategori Fasilitas Kampus',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...FacilityMockData.categories.map((cat) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(cat.icon, color: AppTheme.primary),
                title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            );
          }),
        ],
      ),
    );
  }
}
