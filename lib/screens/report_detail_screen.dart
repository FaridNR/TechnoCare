import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import '../widgets/photo_picker_sheet.dart';
import 'technician_views.dart';

/// Membuka modal bottom sheet pembaruan status tiket sesuai kewenangan Admin atau Teknisi.
Future<void> showAdminStatusUpdateSheet({
  required BuildContext context,
  required FacilityRepository repository,
  required FacilityReport report,
  ValueChanged<ReportStatus>? onUpdated,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final user = repository.currentUser;
  final isTechnicianMode = user?.isTeknisi == true;
  final isAdminMode = user?.isAdmin == true;

  final List<ReportStatus> availableNextStatuses;
  if (isAdminMode) {
    availableNextStatuses = report.status == ReportStatus.dilaporkan
        ? [ReportStatus.diproses, ReportStatus.ditolak]
        : const [];
  } else if (isTechnicianMode) {
    availableNextStatuses = switch (report.status) {
      ReportStatus.diproses => [ReportStatus.diperbaiki],
      ReportStatus.diperbaiki => [ReportStatus.selesai],
      _ => const [],
    };
  } else {
    availableNextStatuses = const [];
  }

  if (availableNextStatuses.isEmpty) {
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isAdminMode
              ? 'Laporan sudah diteruskan atau ditutup dan dipantau dari tim teknisi.'
              : 'Laporan ini sudah selesai atau ditutup.',
        ),
      ),
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) => _AdminStatusUpdateSheetBody(
      repository: repository,
      report: report,
      availableNextStatuses: availableNextStatuses,
      isTechnicianMode: isTechnicianMode,
      messenger: messenger,
      onUpdated: onUpdated,
    ),
  );
}

class _AdminStatusUpdateSheetBody extends StatefulWidget {
  final FacilityRepository repository;
  final FacilityReport report;
  final List<ReportStatus> availableNextStatuses;
  final bool isTechnicianMode;
  final ScaffoldMessengerState messenger;
  final ValueChanged<ReportStatus>? onUpdated;

  const _AdminStatusUpdateSheetBody({
    required this.repository,
    required this.report,
    required this.availableNextStatuses,
    required this.isTechnicianMode,
    required this.messenger,
    this.onUpdated,
  });

  @override
  State<_AdminStatusUpdateSheetBody> createState() => _AdminStatusUpdateSheetBodyState();
}

class _AdminStatusUpdateSheetBodyState extends State<_AdminStatusUpdateSheetBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteController;
  late final TextEditingController _technicianController;
  late ReportStatus _selectedStatus;
  String? _proofPhotoPath;
  String? _proofSourceName;
  bool _photoError = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
    _technicianController = TextEditingController(
      text: widget.report.assignedTechnician ?? '',
    );
    _selectedStatus = widget.availableNextStatuses.first;
  }

  @override
  void dispose() {
    _noteController.dispose();
    _technicianController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final isTechnicianLocked =
        widget.isTechnicianMode && (report.assignedTechnician?.trim().isNotEmpty ?? false);
    final isProofNeeded = widget.isTechnicianMode &&
        (_selectedStatus == ReportStatus.diperbaiki || _selectedStatus == ReportStatus.selesai);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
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
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Pilih Status Baru',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: widget.availableNextStatuses.map((st) {
                  final isSelected = _selectedStatus == st;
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
                        setState(() {
                          _selectedStatus = st;
                          _photoError = false;
                        });
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              if (widget.isTechnicianMode) ...[
                const Text(
                  'Nama Teknisi yang Memperbaiki',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: isTechnicianLocked
                      ? const Key('locked_technician_name_field')
                      : const Key('editable_technician_name_field'),
                  controller: _technicianController,
                  readOnly: isTechnicianLocked,
                  enabled: !isTechnicianLocked,
                  maxLength: 100,
                  decoration: InputDecoration(
                    hintText: 'Masukkan nama teknisi...',
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    filled: isTechnicianLocked,
                    fillColor: isTechnicianLocked ? AppTheme.surfaceMuted : null,
                    suffixIcon: isTechnicianLocked
                        ? const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: AppTheme.textSecondary,
                          )
                        : null,
                    helperText: isTechnicianLocked
                        ? 'Terkunci sesuai nama teknisi saat mengambil tugas awal.'
                        : null,
                    helperMaxLines: 2,
                  ),
                  validator: (val) {
                    if (isTechnicianLocked) return null;
                    if (widget.isTechnicianMode && (val == null || val.trim().isEmpty)) {
                      return 'Nama teknisi wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
              ],
              if (isProofNeeded) ...[
                Text(
                  _selectedStatus == ReportStatus.diperbaiki
                      ? 'Upload Foto Bukti Proses Perbaikan'
                      : 'Upload Foto Bukti Selesai Diperbaiki',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _proofPhotoPath != null
                        ? AppTheme.primaryContainer.withValues(alpha: 0.4)
                        : (_photoError
                            ? AppTheme.urgentRed.withValues(alpha: 0.04)
                            : Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _photoError && _proofPhotoPath == null
                          ? AppTheme.urgentRed
                          : (_proofPhotoPath != null ? AppTheme.primary : AppTheme.border),
                      width: (_proofPhotoPath != null || _photoError) ? 1.5 : 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Semantics(
                            label: _proofPhotoPath != null
                                ? 'Perbesar foto bukti lapangan'
                                : 'Preview foto bukti kosong',
                            button: _proofPhotoPath != null,
                            child: GestureDetector(
                              onTap: () {
                                if (_proofPhotoPath != null) {
                                  showImagePreviewDialog(
                                    context,
                                    _proofPhotoPath!,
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
                                  child: _proofPhotoPath != null
                                      ? buildAppImage(_proofPhotoPath!, fit: BoxFit.cover)
                                      : const Icon(Icons.add_a_photo_outlined, color: AppTheme.primary),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _proofPhotoPath != null
                                      ? 'Foto Bukti Pekerjaan Siap'
                                      : 'Lampirkan Foto Bukti Lapangan',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _proofPhotoPath != null
                                      ? (_proofSourceName != null
                                          ? 'Sumber: $_proofSourceName (Ketuk untuk zoom)'
                                          : 'Foto bukti terlampir (Ketuk untuk zoom)')
                                      : 'Wajib pilih dari Kamera atau Galeri ponsel',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _proofPhotoPath != null ? AppTheme.primary : AppTheme.textSecondary,
                                    fontWeight: _proofPhotoPath != null ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_proofPhotoPath != null) ...[
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20, color: AppTheme.primary),
                              tooltip: 'Ganti Foto',
                              onPressed: () async {
                                final res = await PhotoPickerHelper.pickImageWithSheet(
                                  context,
                                  title: 'Ganti Foto Bukti',
                                  subtitle: 'Ambil dari kamera atau pilih dari galeri',
                                  allowMultiple: false,
                                );
                                if (res != null && mounted) {
                                  setState(() {
                                    _proofPhotoPath = res.path;
                                    _proofSourceName = res.sourceName;
                                    _photoError = false;
                                  });
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20, color: AppTheme.urgentRed),
                              tooltip: 'Hapus Foto',
                              onPressed: () {
                                setState(() {
                                  _proofPhotoPath = null;
                                  _proofSourceName = null;
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                      if (_proofPhotoPath == null) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              minimumSize: const Size(0, 44),
                            ),
                            icon: const Icon(Icons.add_photo_alternate_rounded, size: 16),
                            label: const Text('Pilih Foto', style: TextStyle(fontSize: 12)),
                            onPressed: () async {
                              final res = await PhotoPickerHelper.pickImageWithSheet(
                                context,
                                title: 'Foto Bukti Lapangan',
                                subtitle: 'Ambil foto dari kamera atau pilih file galeri',
                                allowMultiple: false,
                              );
                              if (res != null && mounted) {
                                setState(() {
                                  _proofPhotoPath = res.path;
                                  _proofSourceName = res.sourceName;
                                  _photoError = false;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                      if (_photoError && _proofPhotoPath == null) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Foto bukti wajib dilampirkan',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.urgentRed,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                _selectedStatus == ReportStatus.diperbaiki
                    ? 'Catatan Tindakan Perbaikan'
                    : (_selectedStatus == ReportStatus.ditolak
                        ? 'Alasan Penolakan Laporan'
                        : 'Catatan Tindak Lanjut'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                maxLength: 1500,
                decoration: InputDecoration(
                  hintText: _selectedStatus == ReportStatus.diperbaiki
                      ? 'Contoh: Perbaikan selesai dikerjakan, unit sudah dicek dan normal...'
                      : (_selectedStatus == ReportStatus.ditolak
                          ? 'Contoh: Kerusakan bukan merupakan fasilitas umum kampus...'
                          : 'Tambahkan instruksi atau catatan tindak lanjut...'),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Catatan tindak lanjut wajib diisi'
                    : null,
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedStatus.color,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () {
                  final isFormValid = _formKey.currentState!.validate();
                  final missingProof =
                      isProofNeeded && (_proofPhotoPath == null || _proofPhotoPath!.trim().isEmpty);
                  if (missingProof) {
                    setState(() => _photoError = true);
                  }
                  if (!isFormValid || missingProof) return;

                  final proofUrl = _proofPhotoPath;
                  final enteredTech = _technicianController.text.trim();
                  final techToSave = isTechnicianLocked
                      ? report.assignedTechnician
                      : (enteredTech.isNotEmpty ? enteredTech : report.assignedTechnician);
                  final noteToSave = _noteController.text.trim();
                  final updatedStatus = _selectedStatus;

                  final ok = widget.repository.updateReportStatus(
                    reportId: report.id,
                    nextStatus: updatedStatus,
                    note: noteToSave,
                    assignedTechnician: techToSave,
                    proofPhotoUrl: isProofNeeded ? proofUrl : null,
                  );

                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }

                  widget.messenger.removeCurrentSnackBar();
                  if (ok) {
                    widget.onUpdated?.call(updatedStatus);
                    widget.messenger.showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.primary,
                        content: Text('Status tiket ${report.code} berhasil diperbarui ke ${updatedStatus.label}!'),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  } else {
                    widget.messenger.showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.urgentRed,
                        content: Text(
                          widget.repository.lastDbError ??
                              'Status tiket ${report.code} tidak dapat diperbarui. Tarik layar untuk memuat ulang.',
                        ),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                },
                child: Text(
                  'Simpan Pembaruan Status ke ${_selectedStatus.label}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
    showAdminStatusUpdateSheet(
      context: context,
      repository: widget.repository,
      report: report,
    );
  }

  void _showStudentRatingDialog(FacilityReport report) {
    int rating = report.rating ?? 5;
    final formKey = GlobalKey<FormState>();
    final isAlreadyConfirmed = report.isStudentConfirmed;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return DialogControllerScope(
          initialTexts: [report.ratingComment ?? ''],
          builder: (_, controllers) {
            final commentController = controllers[0];
            return StatefulBuilder(
              builder: (context, setDialogState) {
                return AlertDialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                isAlreadyConfirmed
                    ? 'Ulasan Kepuasan Fasilitas'
                    : 'Konfirmasi & Nilai Perbaikan',
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAlreadyConfirmed
                            ? 'Bagaimana kondisi fasilitas ${report.title} di ${report.room} setelah perbaikan tuntas?'
                            : 'Apakah masalah pada ${report.title} di ${report.room} sudah benar-benar selesai dan berfungsi normal?',
                        style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Beri Bintang Kepuasan Pelayanan:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: List.generate(5, (index) {
                          final starValue = index + 1;
                          return Expanded(
                            child: IconButton(
                              tooltip: 'Beri $starValue bintang',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                              iconSize: 28,
                              icon: Icon(
                                starValue <= rating ? Icons.star : Icons.star_border,
                                color: AppTheme.accent,
                              ),
                              onPressed: () => setDialogState(() => rating = starValue),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: commentController,
                        maxLines: 2,
                        maxLength: 1000,
                        decoration: const InputDecoration(
                          labelText: 'Ulasan / Catatan Pelapor (Wajib)',
                          hintText: 'Contoh: Fasilitas sudah berfungsi normal kembali, terima kasih!',
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Ulasan kepuasan wajib diisi'
                            : null,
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    final commentText = commentController.text.trim();

                    final ok = isAlreadyConfirmed
                        ? widget.repository.rateReportByStudent(
                            reportId: report.id,
                            rating: rating,
                            comment: commentText,
                          )
                        : widget.repository.completeReportByStudent(
                            reportId: report.id,
                            rating: rating,
                            comment: commentText,
                          );
                    if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: ok ? AppTheme.primary : AppTheme.urgentRed,
                        content: Text(
                          ok
                              ? (isAlreadyConfirmed
                                  ? 'Terima kasih! Ulasan kepuasan kamu berhasil disimpan.'
                                  : 'Terima kasih! Laporan telah dikonfirmasi tuntas.')
                              : 'Gagal menyimpan ulasan. Periksa status laporan lalu coba lagi.',
                        ),
                      ),
                    );
                  },
                  child: Text(isAlreadyConfirmed ? 'Simpan Ulasan' : 'Konfirmasi Selesai'),
                ),
              ],
            );
              },
            );
          },
        );
      },
    );
  }

  void _showStudentReopenDialog(FacilityReport report) {
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return DialogControllerScope(
          initialTexts: const [''],
          builder: (_, controllers) {
            final reasonController = controllers[0];
            return AlertDialog(
          title: const Text('Buka Kembali Laporan (Reopen)'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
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
                    maxLength: 1500,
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
                  final ok = widget.repository.reopenReportByStudent(
                    reportId: report.id,
                    reason: reasonController.text.trim(),
                  );
                  if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: ok ? AppTheme.primary : AppTheme.urgentRed,
                      content: Text(
                        ok
                            ? 'Laporan dibuka kembali dan diteruskan ke tim sarpras.'
                            : 'Laporan tidak dapat dibuka kembali. Muat ulang untuk melihat status terbaru.',
                      ),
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final reports = widget.repository.reports;
        final report = reports.where((r) => r.id == widget.reportId).firstOrNull;
        if (report == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Laporan')),
            body: CampusBackground(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.assignment_late_outlined,
                        size: 52,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Laporan Tidak Ditemukan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Data laporan tidak tersedia atau telah dihapus.',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          if (Navigator.canPop(context)) Navigator.pop(context);
                        },
                        child: const Text('Kembali'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final isAdmin = widget.repository.currentRole == UserRole.admin;
        final isTeknisi = widget.repository.currentRole == UserRole.teknisi;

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
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryContainer.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  report.categoryName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                            ),
                            if (report.meTooCount > 1) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceMuted,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppTheme.border),
                                ),
                                child: Text(
                                  '${report.meTooCount} Pelapor Serupa',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                            ],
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
                        if (report.assignedTechnician != null &&
                            report.assignedTechnician!.trim().isNotEmpty) ...[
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      report.photos.length > 1
                                          ? 'Foto Kerusakan (${report.photos.length} Foto)'
                                          : 'Foto Kerusakan dari Pelapor',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const Text(
                                      'Ketuk foto untuk zoom',
                                      style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                    ),
                                  ],
                                ),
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
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      report.proofPhotos.length > 1
                                          ? 'Foto Bukti Selesai (${report.proofPhotos.length} Foto)'
                                          : 'Foto Bukti Selesai Ditindaklanjuti',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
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
                                  color: AppTheme.accent,
                                  size: 18,
                                );
                              }),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${report.rating}.0 / 5.0 (Rating Pelapor)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: AppTheme.textPrimary,
                                  ),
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

                // Action Bar Berdasarkan Role & Kepemilikan Tiket
                if (isAdmin) ...[
                  if (report.status == ReportStatus.dilaporkan)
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
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.visibility_outlined, size: 18, color: AppTheme.primaryDark),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              report.status == ReportStatus.ditolak
                                  ? (report.isCancelledByStudent
                                      ? 'Mode Pemantauan Admin: Dibatalkan oleh pelapor.'
                                      : 'Mode Pemantauan Admin: Laporan ditolak Sarpras.')
                                  : (report.assignedTechnician != null &&
                                          report.assignedTechnician!.trim().isNotEmpty
                                      ? 'Mode Pemantauan Admin: Ditangani oleh ${report.assignedTechnician}.'
                                      : 'Mode Pemantauan Admin: Diteruskan ke tim teknisi.'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                ] else if (isTeknisi) ...[
                  if (report.status == ReportStatus.diproses &&
                      (report.assignedTechnician == null || report.assignedTechnician!.trim().isEmpty))
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryDark,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.handyman_rounded, size: 20),
                      label: const Text(
                        'Ambil Tugas & Tentukan Teknisi',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => showTechnicianClaimSheet(
                        context: context,
                        repository: widget.repository,
                        report: report,
                      ),
                    )
                  else if (report.status == ReportStatus.diproses ||
                      report.status == ReportStatus.diperbaiki)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryDark,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.edit_note_rounded, size: 20),
                      label: const Text(
                        'Perbarui Progres Perbaikan (Teknisi)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => _showAdminStatusUpdateModal(report),
                    )
                  else if (report.isWaitingStudentConfirmation)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: const Text(
                        'Menunggu konfirmasi selesai dan ulasan kepuasan dari mahasiswa pelapor (4/4).',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ] else if (widget.repository.isReportOwner(report)) ...[
                  // Tombol Aksi Sisi Mahasiswa Pemilik Laporan (Konfirmasi wajib pada tahap 4/4 Selesai)
                  if (report.isWaitingStudentConfirmation) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: const Text(
                        'Sarpras telah menandai laporan di tahap 4/4 (Selesai). Mohon cek fasilitas lalu konfirmasi apakah sudah benar-benar tuntas atau masih bermasalah.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ),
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
                  ] else if (report.isTrulyCompleted) ...[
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
                        showDialog<void>(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            title: const Text('Batalkan Laporan?'),
                            content: Text(
                              'Laporan ${report.code} akan dibatalkan permanen dan tidak diproses oleh tim sarpras. Lanjutkan?',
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
                                  backgroundColor: AppTheme.urgentRed,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                                  final ok = widget.repository.cancelReportByStudent(report.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: ok ? AppTheme.primary : AppTheme.urgentRed,
                                      content: Text(
                                        ok
                                            ? 'Laporan berhasil dibatalkan.'
                                            : 'Laporan tidak dapat dibatalkan karena statusnya sudah berubah.',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('Ya, Batalkan'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ] else if (report.status != ReportStatus.selesai &&
                    report.status != ReportStatus.ditolak) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: widget.repository.hasSupportedReport(report.id)
                          ? AppTheme.textSecondary
                          : AppTheme.accent,
                      side: BorderSide(
                        color: widget.repository.hasSupportedReport(report.id)
                            ? AppTheme.border
                            : AppTheme.accent,
                        width: 1.3,
                      ),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: Icon(
                      widget.repository.hasSupportedReport(report.id)
                          ? Icons.check_circle_outline_rounded
                          : Icons.thumb_up_alt_outlined,
                      size: 18,
                    ),
                    label: Text(
                      widget.repository.hasSupportedReport(report.id)
                          ? 'Sudah Didukung (${report.meTooCount})'
                          : 'Saya Juga Mengalami (${report.meTooCount})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: widget.repository.hasSupportedReport(report.id)
                        ? null
                        : () {
                            if (widget.repository.supportExistingReport(report.id)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Dukungan kamu untuk ${report.code} berhasil ditambahkan!'),
                                ),
                              );
                            }
                          },
                  ),
                  const SizedBox(height: 16),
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
                                      Expanded(
                                        child: Text(
                                          entry.status.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: entry.status.color,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          _formatTime(entry.timestamp),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary,
                                          ),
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
                                          Flexible(
                                            child: Text(
                                              'Foto Bukti Lapangan Terverifikasi',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: AppTheme.primary,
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
    if (diff.inMinutes < 1) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m yang lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}j yang lalu';
    } else {
      return '${diff.inDays}h yang lalu';
    }
  }
}
