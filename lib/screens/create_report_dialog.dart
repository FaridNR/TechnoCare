import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import '../widgets/photo_picker_sheet.dart';
import 'report_detail_screen.dart';

class CreateReportScreen extends StatefulWidget {
  final FacilityRepository repository;
  final String? initialTitle;

  const CreateReportScreen({
    super.key,
    required this.repository,
    this.initialTitle,
  });

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();

  FacilityCategory? _selectedCategory;
  late String _selectedBuilding;
  final _roomController = TextEditingController();
  late final TextEditingController _titleController;
  final _descController = TextEditingController();

  final List<String> _attachedPhotos = [];
  bool _photoError = false;
  bool _isSubmitting = false;
  static const int _maxPhotos = 5;

  @override
  void initState() {
    super.initState();
    final categories = widget.repository.categories;
    final buildings = widget.repository.buildings;
    _selectedCategory = categories.isNotEmpty ? categories.first : null;
    _selectedBuilding = buildings.isNotEmpty ? buildings.first : '';
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
  }

  @override
  void dispose() {
    _roomController.dispose();
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  FacilityCategory? _resolveSelectedCategory(List<FacilityCategory> categories) {
    if (categories.isEmpty) return null;
    if (_selectedCategory == null) return categories.first;
    return categories.where((c) => c.id == _selectedCategory!.id).firstOrNull ??
        categories.first;
  }

  String _resolveSelectedBuilding(List<String> buildings) {
    if (buildings.isEmpty) return '';
    return buildings.contains(_selectedBuilding) ? _selectedBuilding : buildings.first;
  }

  bool _isPickingPhoto = false;

  Future<void> _pickPhoto() async {
    if (_isSubmitting || _isPickingPhoto) return;
    if (_attachedPhotos.length >= _maxPhotos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maksimal lampiran adalah 5 foto.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _isPickingPhoto = true;
    final result = await PhotoPickerHelper.pickImageWithSheet(
      context,
      title: 'Lampirkan Foto Kerusakan',
      subtitle: 'Pilih kamera untuk memotret atau galeri untuk memilih foto',
    );
    _isPickingPhoto = false;
    if (!mounted) return;
    if (result != null) {
      setState(() {
        final toAdd = result.paths.isNotEmpty ? result.paths : [result.path];
        for (final p in toAdd) {
          if (!_attachedPhotos.contains(p) && _attachedPhotos.length < _maxPhotos) {
            _attachedPhotos.add(p);
          }
        }
        if (_attachedPhotos.isNotEmpty) {
          _photoError = false;
        }
      });
    }
  }

  void _resetForm() {
    _roomController.clear();
    _titleController.clear();
    _descController.clear();
    final categories = widget.repository.categories;
    final buildings = widget.repository.buildings;
    setState(() {
      _selectedCategory = categories.isNotEmpty ? categories.first : null;
      _selectedBuilding = buildings.isNotEmpty ? buildings.first : '';
      _attachedPhotos.clear();
      _photoError = false;
    });
    _formKey.currentState?.reset();
  }

  Future<void> _submitReport() async {
    final effectiveCategory = _resolveSelectedCategory(widget.repository.categories);
    final effectiveBuilding = _resolveSelectedBuilding(widget.repository.buildings);
    final isFormValid = _formKey.currentState!.validate();
    final hasPhoto = _attachedPhotos.isNotEmpty;
    if (!hasPhoto) {
      setState(() => _photoError = true);
    }
    if (effectiveCategory == null || effectiveBuilding.isEmpty) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.urgentRed,
          content: Text(
            'Data gedung atau kategori fasilitas belum tersedia. Muat ulang aplikasi lalu coba lagi.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (isFormValid && hasPhoto) {
      // Simpan salinan list foto sebelum form dikosongkan
      final photosToSubmit = List<String>.from(_attachedPhotos);

      setState(() => _isSubmitting = true);
      final FacilityReport report;
      try {
        report = await widget.repository.createReport(
          categoryId: effectiveCategory.id,
          categoryName: effectiveCategory.name,
          building: effectiveBuilding,
          room: _roomController.text.trim(),
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          photos: photosToSubmit,
        );
      } catch (e) {
        debugPrint('Create report error: $e');
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.urgentRed,
            content: Text('Laporan belum terkirim. Periksa koneksi internet lalu kirim ulang.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      // Kosongkan dan reset formulir seketika setelah laporan berhasil dibuat
      _resetForm();

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogCtx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.check_circle, color: AppTheme.primary, size: 28),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Laporan Diterima',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kode Laporan: ${report.code}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  'Laporan kerusakan di ${report.building} (${report.room}) telah masuk ke antrian sarpras dengan status Dilaporkan.',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                if (Navigator.canPop(context)) Navigator.pop(context);
              },
              child: const Text('Ke Beranda'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
              onPressed: () {
                final navigator = Navigator.of(context);
                if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                final route = MaterialPageRoute(
                  builder: (_) => ReportDetailScreen(
                    reportId: report.id,
                    repository: widget.repository,
                  ),
                );
                if (navigator.canPop()) {
                  navigator.pushReplacement(route);
                } else {
                  navigator.push(route);
                }
              },
              child: const Text('Lihat Detail Tiket'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final categories = widget.repository.categories;
        final buildings = widget.repository.buildings;
        final effectiveCategory = _resolveSelectedCategory(categories);
        final effectiveBuilding = _resolveSelectedBuilding(buildings);
        final similarReports = effectiveCategory == null
            ? <FacilityReport>[]
            : widget.repository.findSimilarActiveReports(
                building: effectiveBuilding,
                categoryId: effectiveCategory.id,
              );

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
              child: const Icon(Icons.add_task_rounded, color: AppTheme.primaryDark, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buat Laporan Kerusakan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                  ),
                  Text(
                    'Layanan Pelaporan Fasilitas Kampus UM',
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
          child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Kategori Fasilitas
              const Text(
                '1. Pilih Kategori Fasilitas',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories.map((cat) {
                  final isSelected = effectiveCategory?.id == cat.id;
                  return ChoiceChip(
                    avatar: Icon(
                      cat.icon,
                      size: 16,
                      color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                    ),
                    label: Text(cat.name),
                    selected: isSelected,
                    selectedColor: AppTheme.primaryContainer,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _selectedCategory = cat);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // 2. Lokasi di Kampus Universitas Mulia
              const Text(
                '2. Lokasi di Kampus Universitas Mulia',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),

              // Dropdown Gedung
              const Text('Gedung Kampus', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              StyledDropdownFormField<String>(
                value: effectiveBuilding.isNotEmpty ? effectiveBuilding : null,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.apartment_rounded, size: 20, color: AppTheme.primaryDark),
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                items: buildings.map((bldg) {
                  return AppDropdownItem(
                    value: bldg,
                    label: bldg,
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedBuilding = val);
                },
              ),
              const SizedBox(height: 12),

              // Deskripsi Ruangan / Area (Bebas diisi)
              const Text('Ruangan / Area (Bebas Diisi)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              TextFormField(
                controller: _roomController,
                maxLength: 80,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Lab Jaringan Lt. 2, Ruang B-204, Studio Siaran, Toilet Lt. 1...',
                  counterText: '',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Deskripsi ruangan / area wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // Deteksi Laporan Serupa di Gedung & Kategori yang Sama (FR-06)
              if (similarReports.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.accent.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.info_outline, color: AppTheme.accent, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Kendala Serupa Ditemukan di Gedung Ini',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Laporan "${similarReports.first.title}" di ${similarReports.first.room} (${similarReports.first.code}) sedang berstatus ${similarReports.first.status.label}. Kamu bisa ikut mendukung tanpa membuat tiket baru.',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.accent,
                            side: const BorderSide(color: AppTheme.accent),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: const Icon(Icons.thumb_up_alt_outlined, size: 16),
                          label: Text(
                            widget.repository.hasSupportedReport(similarReports.first.id)
                                ? 'Sudah Didukung (${similarReports.first.meTooCount})'
                                : 'Saya Juga Mengalami (${similarReports.first.meTooCount})',
                          ),
                          onPressed: (_isSubmitting ||
                                  widget.repository.hasSupportedReport(similarReports.first.id))
                              ? null
                              : () {
                                  final ok = widget.repository
                                      .supportExistingReport(similarReports.first.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: ok ? AppTheme.primary : AppTheme.urgentRed,
                                      content: Text(
                                        ok
                                            ? 'Dukungan kamu untuk ${similarReports.first.code} berhasil dicatat!'
                                            : 'Dukungan tidak dapat dicatat saat ini.',
                                      ),
                                    ),
                                  );
                                  if (ok && Navigator.canPop(context)) Navigator.pop(context);
                                },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 3. Detail Kerusakan
              const Text(
                '3. Detail Kerusakan Fasilitas',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 10),

              const Text('Judul Singkat Kerusakan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                maxLength: 100,
                decoration: const InputDecoration(
                  hintText: 'Contoh: AC berisik dan tidak dingin',
                  counterText: '',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Judul laporan wajib diisi' : null,
              ),
              const SizedBox(height: 12),

              const Text('Deskripsi Lengkap', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Jelaskan kronologi atau kondisi kerusakan yang dialami...',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Deskripsi kerusakan wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // Lampirkan Foto (Wajib Minimal 1, Maksimal 5 - Kamera atau Galeri)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _attachedPhotos.isNotEmpty
                      ? AppTheme.primaryContainer.withValues(alpha: 0.25)
                      : (_photoError
                          ? AppTheme.urgentRed.withValues(alpha: 0.04)
                          : Colors.white),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _photoError && _attachedPhotos.isEmpty
                        ? AppTheme.urgentRed
                        : (_attachedPhotos.isNotEmpty ? AppTheme.primary : AppTheme.border),
                    width: (_attachedPhotos.isNotEmpty || _photoError) ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _attachedPhotos.isNotEmpty
                                ? Icons.photo_library_rounded
                                : Icons.add_a_photo_outlined,
                            color: AppTheme.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _attachedPhotos.isNotEmpty
                                    ? 'Foto Kerusakan Terlampir (${_attachedPhotos.length}/$_maxPhotos)'
                                    : 'Lampirkan Foto Kerusakan',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                _attachedPhotos.isNotEmpty
                                    ? 'Ketuk foto untuk zoom layar penuh'
                                    : 'Wajib lampirkan minimal 1 foto (Maks. $_maxPhotos)',
                                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        if (_attachedPhotos.length < _maxPhotos)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              minimumSize: const Size(0, 44),
                            ),
                            icon: const Icon(Icons.add_photo_alternate_rounded, size: 15),
                            label: Text(
                              _attachedPhotos.isEmpty ? 'Pilih Foto' : 'Tambah',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: _isSubmitting ? null : _pickPhoto,
                          ),
                      ],
                    ),
                    if (_photoError && _attachedPhotos.isEmpty) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Minimal 1 foto kerusakan wajib dilampirkan',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.urgentRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (_attachedPhotos.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 84,
                        child: ListView.separated(
                          padding: const EdgeInsets.only(top: 6),
                          scrollDirection: Axis.horizontal,
                          itemCount: _attachedPhotos.length + (_attachedPhotos.length < _maxPhotos ? 1 : 0),
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            if (idx == _attachedPhotos.length) {
                              // Tombol Tambah di ujung daftar thumbnail
                              return InkWell(
                                onTap: _isSubmitting ? null : _pickPhoto,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppTheme.primary.withValues(alpha: 0.5)),
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_circle_outline_rounded, color: AppTheme.primary, size: 22),
                                      SizedBox(height: 2),
                                      Text(
                                        'Tambah',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primary),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            final photoPath = _attachedPhotos[idx];
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                GestureDetector(
                                  onTap: () => showImagePreviewDialog(
                                    context,
                                    photoPath,
                                    'Foto Kerusakan #${idx + 1}',
                                  ),
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppTheme.border),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(7),
                                      child: buildAppImage(photoPath, fit: BoxFit.cover),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 4,
                                  left: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.65),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '#${idx + 1}',
                                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: -12,
                                  right: -12,
                                  child: Semantics(
                                    label: 'Hapus foto ke-${idx + 1}',
                                    button: true,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: _isSubmitting
                                          ? null
                                          : () => setState(() => _attachedPhotos.removeAt(idx)),
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.all(3),
                                            decoration: const BoxDecoration(
                                              color: AppTheme.urgentRed,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.close, size: 12, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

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
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _isSubmitting ? 'Mengirim laporan...' : 'Kirim Laporan Kerusakan',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _isSubmitting ? null : _submitReport,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    ),
  );
      },
    );
  }
}
