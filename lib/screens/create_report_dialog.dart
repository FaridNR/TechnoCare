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

  ReportPriority _selectedPriority = ReportPriority.sedang;
  final List<String> _attachedPhotos = [];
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

  Future<void> _pickPhoto() async {
    if (_attachedPhotos.length >= _maxPhotos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maksimal lampiran adalah 5 foto.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final result = await PhotoPickerHelper.pickImageWithSheet(
      context,
      title: 'Lampirkan Foto Kerusakan',
      subtitle: 'Pilih kamera untuk memotret atau galeri untuk memilih foto',
    );
    if (result != null) {
      setState(() {
        final toAdd = result.paths.isNotEmpty ? result.paths : [result.path];
        for (final p in toAdd) {
          if (!_attachedPhotos.contains(p) && _attachedPhotos.length < _maxPhotos) {
            _attachedPhotos.add(p);
          }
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
      _selectedPriority = ReportPriority.sedang;
      _attachedPhotos.clear();
    });
    _formKey.currentState?.reset();
  }

  void _submitReport() {
    if (_formKey.currentState!.validate() && _selectedCategory != null) {
      // Simpan salinan list foto sebelum form dikosongkan
      final photosToSubmit = List<String>.from(_attachedPhotos);

      final report = widget.repository.createReport(
        categoryId: _selectedCategory!.id,
        categoryName: _selectedCategory!.name,
        building: _selectedBuilding,
        room: _roomController.text.trim(),
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        priority: _selectedPriority,
        photos: photosToSubmit,
      );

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
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.priority_high, size: 16, color: AppTheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tingkat Urgensi: ${_selectedPriority.label}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primary),
                        ),
                      ),
                    ],
                  ),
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
                if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                if (Navigator.canPop(context)) Navigator.pop(context);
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
              child: const Text('Lihat Detail Tiket'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final similarReports = _selectedCategory == null
        ? <FacilityReport>[]
        : widget.repository.findSimilarActiveReports(
            building: _selectedBuilding,
            categoryId: _selectedCategory!.id,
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
                children: widget.repository.categories.map((cat) {
                  final isSelected = _selectedCategory?.id == cat.id;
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
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: widget.repository.buildings.contains(_selectedBuilding)
                    ? _selectedBuilding
                    : (widget.repository.buildings.isNotEmpty ? widget.repository.buildings.first : null),
                items: widget.repository.buildings.map((bldg) {
                  return DropdownMenuItem(
                    value: bldg,
                    child: Text(bldg, overflow: TextOverflow.ellipsis, maxLines: 1),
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
                decoration: const InputDecoration(
                  hintText: 'Contoh: Lab Jaringan Lt. 2, Ruang B-204, Studio Siaran, Toilet Lt. 1...',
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
                        height: 36,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.accent,
                            side: const BorderSide(color: AppTheme.accent),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: const Icon(Icons.thumb_up_alt_outlined, size: 16),
                          label: Text('Saya Juga Mengalami (${similarReports.first.meTooCount})'),
                          onPressed: () {
                            widget.repository.supportExistingReport(similarReports.first.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Dukungan kamu untuk ${similarReports.first.code} berhasil dicatat!'),
                              ),
                            );
                            if (Navigator.canPop(context)) Navigator.pop(context);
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
              const SizedBox(height: 8),

              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Judul Singkat Kerusakan',
                  hintText: 'Contoh: AC berisik dan tidak dingin',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Judul laporan wajib diisi' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Lengkap',
                  hintText: 'Jelaskan kronologi atau kondisi kerusakan yang dialami...',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Deskripsi kerusakan wajib diisi' : null,
              ),
              const SizedBox(height: 12),

              // Tingkat Urgensi (Sesuai instruksi: tanpa estimasi waktu)
              const Text('Tingkat Urgensi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              DropdownButtonFormField<ReportPriority>(
                isExpanded: true,
                initialValue: _selectedPriority,
                items: ReportPriority.values.map((p) {
                  return DropdownMenuItem(
                    value: p,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: p.color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(p.label, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedPriority = val);
                },
              ),
              const SizedBox(height: 14),

              // Lampirkan Foto (Bisa Lebih Dari 1 - Kamera atau Galeri)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _attachedPhotos.isNotEmpty
                      ? AppTheme.primaryContainer.withValues(alpha: 0.25)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _attachedPhotos.isNotEmpty ? AppTheme.primary : AppTheme.border,
                    width: _attachedPhotos.isNotEmpty ? 1.5 : 1.0,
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
                                    : 'Bisa pilih lebih dari 1 foto (Kamera/Galeri)',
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
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.add_photo_alternate_rounded, size: 15),
                            label: Text(
                              _attachedPhotos.isEmpty ? 'Pilih Foto' : '+ Tambah',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: _pickPhoto,
                          ),
                      ],
                    ),
                    if (_attachedPhotos.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 76,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _attachedPhotos.length + (_attachedPhotos.length < _maxPhotos ? 1 : 0),
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            if (idx == _attachedPhotos.length) {
                              // Tombol Tambah di ujung daftar thumbnail
                              return InkWell(
                                onTap: _pickPhoto,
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
                                        '+ Foto',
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
                                  top: -4,
                                  right: -4,
                                  child: GestureDetector(
                                    onTap: () => setState(() => _attachedPhotos.removeAt(idx)),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: AppTheme.urgentRed,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, size: 12, color: Colors.white),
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
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('Kirim Laporan Kerusakan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  onPressed: _submitReport,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    ),
  );
}
}
