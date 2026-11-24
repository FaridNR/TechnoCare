import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import '../widgets/photo_picker_sheet.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;
  final FacilityRepository repository;

  const ReportDetailScreen({
    super.key,
    required this.reportId,
    required this.repository,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  void _showAdminStatusUpdateModal(FacilityReport report) {
    final messenger = ScaffoldMessenger.of(context);
    final noteController = TextEditingController();
    final technicianController = TextEditingController(
      text: (report.assignedTechnician != null && report.assignedTechnician!.isNotEmpty)
          ? report.assignedTechnician
          : 'Pak Bambang (HVAC)',
    );
    ReportStatus? selectedStatus;
    ReportPriority selectedPriority = report.priority;
    String? proofPhotoPath = report.proofPhotos.isNotEmpty ? report.proofPhotos.last : null;
    String? proofSourceName;

    // Tentukan opsi status berikutnya yang valid sesuai PRD Bab 5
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
    }

    if (availableNextStatuses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan ini sudah selesai atau ditutup.')),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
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
                            child: Text(
                              'Pembaruan Status: ${report.code}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              if (Navigator.canPop(sheetCtx)) {
                                Navigator.pop(sheetCtx);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      const Text(
                        'Pilih Status Berikutnya',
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

                      // Jika transisi ke Diproses: Atur prioritas & penugasan teknisi
                      if (selectedStatus == ReportStatus.diproses) ...[
                        const Text(
                          'Tingkat Prioritas Penanganan',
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
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: p.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(p.label, overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setSheetState(() => selectedPriority = val);
                            }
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

                      // Jika transisi ke Diperbaiki / Selesai: Upload foto bukti selesai ditindaklanjuti
                      if (selectedStatus == ReportStatus.diperbaiki || selectedStatus == ReportStatus.selesai) ...[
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
                                          ? 'Foto Bukti Pekerjaan Siap'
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

                      // Catatan Pembaruan (Opsional)
                      Text(
                        selectedStatus == ReportStatus.diperbaiki
                            ? 'Catatan Tindakan Perbaikan (Opsional)'
                            : (selectedStatus == ReportStatus.ditolak
                                ? 'Alasan Penolakan Laporan (Opsional)'
                                : 'Catatan Pembaruan (Opsional)'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: noteController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: selectedStatus == ReportStatus.diperbaiki
                              ? 'Contoh: Perbaikan selesai dikerjakan, unit sudah dicek dan normal...'
                              : (selectedStatus == ReportStatus.ditolak
                                  ? 'Contoh: Kerusakan bukan merupakan fasilitas umum kampus...'
                                  : 'Tambahkan instruksi atau estimasi waktu pengerjaan...'),
                        ),
                      ),
                      const SizedBox(height: 18),

                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: selectedStatus?.color ?? AppTheme.primary,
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

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Status laporan ${report.code} berhasil diperbarui ke ${updatedStatus.label}.'),
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          }
                        },
                        child: Text('Simpan Perubahan ke ${selectedStatus?.label ?? ""}'),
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

  void _showStudentRatingDialog(FacilityReport report) {
    int rating = report.rating ?? 5;
    final commentController = TextEditingController(text: report.ratingComment ?? '');
    final isAlreadyResolved = report.status == ReportStatus.selesai;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(isAlreadyResolved ? 'Ulasan Kepuasan Fasilitas' : 'Konfirmasi & Nilai Perbaikan'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAlreadyResolved
                        ? 'Bagaimana kondisi fasilitas ${report.title} di ${report.room} setelah perbaikan selesai?'
                        : 'Apakah masalah pada ${report.title} di ${report.room} sudah tertangani dengan baik?',
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Beri Bintang Kepuasan Pelayanan:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1;
                      return IconButton(
                        iconSize: 32,
                        icon: Icon(
                          starValue <= rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                        ),
                        onPressed: () => setDialogState(() => rating = starValue),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: commentController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Ulasan / Catatan Pelapor',
                      hintText: 'Contoh: Fasilitas sudah berfungsi normal kembali, terima kasih!',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                  },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    final commentText = commentController.text.trim().isEmpty
                        ? (isAlreadyResolved
                            ? 'Fasilitas sudah berfungsi baik.'
                            : 'Perbaikan telah dikonfirmasi selesai oleh mahasiswa.')
                        : commentController.text.trim();

                    if (isAlreadyResolved) {
                      widget.repository.rateReportByStudent(
                        reportId: report.id,
                        rating: rating,
                        comment: commentText,
                      );
                    } else {
                      widget.repository.completeReportByStudent(
                        reportId: report.id,
                        rating: rating,
                        comment: commentText,
                      );
                    }
                    if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isAlreadyResolved
                            ? 'Terima kasih! Ulasan kepuasan kamu berhasil disimpan.'
                            : 'Terima kasih! Laporan telah ditutup dengan sukses.'),
                      ),
                    );
                  },
                  child: Text(isAlreadyResolved ? 'Simpan Ulasan' : 'Konfirmasi Selesai'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showStudentReopenDialog(FacilityReport report) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Buka Kembali Laporan (Reopen)'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jika fasilitas masih bermasalah setelah perbaikan, laporkan kembali alasan kendala yang belum tuntas.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alasan Belum Tuntas (Wajib)',
                    hintText: 'Contoh: Masih bocor ketika hujan deras siang tadi...',
                  ),
                  validator: (val) =>
                      (val == null || val.trim().isEmpty) ? 'Alasan wajib diisi' : null,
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
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accent),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  widget.repository.reopenReportByStudent(
                    reportId: report.id,
                    reason: reasonController.text.trim(),
                  );
                  if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Laporan dibuka kembali dan diteruskan ke tim sarpras.'),
                    ),
                  );
                }
              },
              child: const Text('Ajukan Reopen'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final reports = widget.repository.reports;
        final report = reports.firstWhere(
          (r) => r.id == widget.reportId,
          orElse: () => reports.first,
        );

        final isAdmin = widget.repository.currentRole == UserRole.admin;

        return Scaffold(
          appBar: AppBar(
            title: Text(report.code),
            actions: [
              // Badge Status di AppBar
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: report.status.containerColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: report.status.color.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(report.status.icon, size: 14, color: report.status.color),
                    const SizedBox(width: 4),
                    Text(
                      report.status.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: report.status.color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: CampusBackground(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Ringkasan Laporan
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: report.priority.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Prioritas: ${report.priority.label}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: report.priority.color,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (report.meTooCount > 1)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${report.meTooCount} Pelapor Serupa',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          report.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          report.description,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const Divider(height: 24, color: AppTheme.border),

                        // Lokasi & Kategori Details
                        _buildDetailRow(
                          icon: Icons.location_on_outlined,
                          label: 'Lokasi',
                          value: '${report.building} - ${report.room}',
                        ),
                        const SizedBox(height: 8),
                        _buildDetailRow(
                          icon: Icons.category_outlined,
                          label: 'Kategori',
                          value: report.categoryName,
                        ),
                        const SizedBox(height: 8),
                        _buildDetailRow(
                          icon: Icons.person_outline,
                          label: 'Pelapor',
                          value: '${report.reporterName} (${report.reporterNim})',
                        ),
                        if (report.assignedTechnician != null) ...[
                          const SizedBox(height: 8),
                          _buildDetailRow(
                            icon: Icons.handyman_outlined,
                            label: 'Teknisi Ditugaskan',
                            value: report.assignedTechnician!,
                            highlightColor: AppTheme.primary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Foto Kerusakan dari Pelapor (Kondisi Awal)
                if (report.photos.isNotEmpty) ...[
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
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
                                child: const Icon(Icons.report_problem_outlined, color: AppTheme.primary, size: 18),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  report.photos.length > 1
                                      ? 'Foto Kerusakan (${report.photos.length} Foto)'
                                      : 'Foto Kerusakan dari Pelapor',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const Text(
                                'Ketuk untuk zoom',
                                style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (report.photos.length == 1)
                            GestureDetector(
                              onTap: () => showImagePreviewDialog(
                                context,
                                report.photos.first,
                                'Foto Kerusakan: ${report.code}',
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 180,
                                  width: double.infinity,
                                  color: const Color(0xFFF1F5F9),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      buildAppImage(report.photos.first, fit: BoxFit.cover),
                                      Positioned(
                                        bottom: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.65),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.zoom_in_rounded, size: 14, color: Colors.white),
                                              SizedBox(width: 4),
                                              Text(
                                                'Kondisi Dilaporkan',
                                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 130,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: report.photos.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 10),
                                itemBuilder: (context, idx) {
                                  final p = report.photos[idx];
                                  return GestureDetector(
                                    onTap: () => showImagePreviewDialog(
                                      context,
                                      p,
                                      'Foto Kerusakan #${idx + 1}: ${report.code}',
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 130,
                                        height: 130,
                                        color: const Color(0xFFF1F5F9),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            buildAppImage(p, fit: BoxFit.cover),
                                            Positioned(
                                              bottom: 6,
                                              right: 6,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withValues(alpha: 0.65),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  'Foto #${idx + 1}',
                                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                            ),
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
                  ),
                  const SizedBox(height: 16),
                ],

                // Foto Bukti Selesai Ditindaklanjuti
                if (report.proofPhotos.isNotEmpty) ...[
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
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
                                child: const Icon(Icons.verified, color: AppTheme.primary, size: 18),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  report.proofPhotos.length > 1
                                      ? 'Foto Bukti Selesai (${report.proofPhotos.length} Foto)'
                                      : 'Foto Bukti Selesai Ditindaklanjuti',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Terverifikasi Sarpras',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (report.proofPhotos.length == 1)
                            GestureDetector(
                              onTap: () => showImagePreviewDialog(
                                context,
                                report.proofPhotos.last,
                                'Foto Bukti Selesai: ${report.code}',
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 180,
                                  width: double.infinity,
                                  color: const Color(0xFFF1F5F9),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      buildAppImage(report.proofPhotos.last, fit: BoxFit.cover),
                                      Positioned(
                                        bottom: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.65),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.zoom_in_rounded, size: 14, color: Colors.white),
                                              SizedBox(width: 4),
                                              Text(
                                                'Hasil Perbaikan',
                                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 130,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: report.proofPhotos.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 10),
                                itemBuilder: (context, idx) {
                                  final p = report.proofPhotos[idx];
                                  return GestureDetector(
                                    onTap: () => showImagePreviewDialog(
                                      context,
                                      p,
                                      'Bukti #${idx + 1}: ${report.code}',
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 130,
                                        height: 130,
                                        color: const Color(0xFFF1F5F9),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            buildAppImage(p, fit: BoxFit.cover),
                                            Positioned(
                                              bottom: 6,
                                              right: 6,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withValues(alpha: 0.65),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  'Bukti #${idx + 1}',
                                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                            ),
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
                  ),
                  const SizedBox(height: 16),
                ],

                // Rating & Ulasan Jika Ada
                if (report.rating != null) ...[
                  Card(
                    color: AppTheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ...List.generate(5, (idx) {
                                return Icon(
                                  idx < report.rating! ? Icons.star : Icons.star_border,
                                  color: Colors.amber,
                                  size: 18,
                                );
                              }),
                              const SizedBox(width: 8),
                              Text(
                                '${report.rating}.0 / 5.0 (Rating Pelapor)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          if (report.ratingComment != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '"${report.ratingComment}"',
                              style: const TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Action Bar Berdasarkan Role
                if (isAdmin) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryDark,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 20),
                    label: const Text('Perbarui Status Laporan (Admin Sarpras)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    onPressed: () => _showAdminStatusUpdateModal(report),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  // Tombol Aksi Sisi Mahasiswa
                  if (report.status == ReportStatus.diperbaiki) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryDark,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            icon: const Icon(Icons.check_circle_rounded, size: 18),
                            label: const Text('Konfirmasi Selesai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            onPressed: () => _showStudentRatingDialog(report),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.accent,
                              side: const BorderSide(color: AppTheme.accent, width: 1.5),
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: const Text('Buka Kembali', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            onPressed: () => _showStudentReopenDialog(report),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ] else if (report.status == ReportStatus.selesai) ...[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15803D),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.star_rounded, size: 20),
                      label: Text(
                        report.rating == null
                            ? 'Beri Rating & Ulasan Kepuasan'
                            : 'Perbarui Rating & Ulasan Kepuasan',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () => _showStudentRatingDialog(report),
                    ),
                    const SizedBox(height: 16),
                  ] else if (report.status == ReportStatus.dilaporkan) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.urgentRed,
                        side: const BorderSide(color: AppTheme.urgentRed, width: 1.2),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Batalkan Laporan Ini', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      onPressed: () {
                        widget.repository.cancelReportByStudent(report.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Laporan berhasil dibatalkan.')),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ],

                // Linimasa Progres Penanganan (FR-04)
                const Text(
                  'Linimasa Riwayat Penanganan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: report.timeline.length,
                      separatorBuilder: (_, _) => const Divider(height: 24, color: AppTheme.border),
                      itemBuilder: (context, idx) {
                        // Urutkan dari yang terbaru di atas sesuai FR-04
                        final entry = report.timeline[report.timeline.length - 1 - idx];
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: entry.status.containerColor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                entry.status.icon,
                                color: entry.status.color,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        entry.status.label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: entry.status.color,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        _formatTime(entry.timestamp),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    entry.actor,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    entry.note,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                      height: 1.3,
                                    ),
                                  ),
                                  if (entry.proofPhotoUrl != null) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppTheme.background,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppTheme.border),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_circle, size: 14, color: AppTheme.primary),
                                          SizedBox(width: 6),
                                          Text(
                                            'Foto Bukti Lapangan Terverifikasi',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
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

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? highlightColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: highlightColor ?? AppTheme.textSecondary),
        const SizedBox(width: 8),
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: highlightColor ?? AppTheme.textPrimary,
              fontWeight: highlightColor != null ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m yang lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}j yang lalu';
    } else {
      return '${diff.inDays}h yang lalu';
    }
  }
}
