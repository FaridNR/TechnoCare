import 'package:flutter/material.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_picker_sheet.dart';
import 'report_detail_screen.dart';

class CreateReportScreen extends StatefulWidget {
  final FacilityRepository repository;

  const CreateReportScreen({super.key, required this.repository});

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();

  FacilityCategory? _selectedCategory;
  String _selectedBuilding = FacilityMockData.buildings.first;
  final _roomController = TextEditingController();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  ReportPriority _selectedPriority = ReportPriority.sedang;
  String? _attachedPhotoPath;
  String? _photoSourceName;

  @override
  void initState() {
    super.initState();
    _selectedCategory = FacilityMockData.categories.first;
  }

  Future<void> _pickPhoto() async {
    final result = await PhotoPickerHelper.pickImageWithSheet(
      context,
      title: 'Lampirkan Foto Kerusakan',
      subtitle: 'Pilih kamera untuk memotret atau galeri untuk memilih foto',
    );
    if (result != null) {
      setState(() {
        _attachedPhotoPath = result.path;
        _photoSourceName = result.sourceName;
      });
    }
  }

  void _submitReport() {
    if (_formKey.currentState!.validate() && _selectedCategory != null) {
      final report = widget.repository.createReport(
        categoryId: _selectedCategory!.id,
        categoryName: _selectedCategory!.name,
        building: _selectedBuilding,
        room: _roomController.text.trim(),
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        priority: _selectedPriority,
        photos: _attachedPhotoPath != null ? [_attachedPhotoPath!] : [],
      );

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
          content: Column(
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
      appBar: AppBar(
        title: const Text('Buat Laporan Kerusakan'),
      ),
      body: SingleChildScrollView(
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
                children: FacilityMockData.categories.map((cat) {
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

              // Dropdown Gedung (Gedung Putih, Gedung Chengho, Gedung FEB, Gedung Teknik, Domain Radio)
              const Text('Gedung Kampus', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selectedBuilding,
                items: FacilityMockData.buildings.map((bldg) {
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

              // Lampirkan Foto (Kamera atau Galeri)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _attachedPhotoPath != null
                      ? AppTheme.primaryContainer.withValues(alpha: 0.3)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _attachedPhotoPath != null ? AppTheme.primary : AppTheme.border,
                    width: _attachedPhotoPath != null ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    if (_attachedPhotoPath != null)
                      GestureDetector(
                        onTap: () => showImagePreviewDialog(
                          context,
                          _attachedPhotoPath!,
                          'Pratinjau Foto Kerusakan',
                        ),
                        child: Container(
                          width: 48,
                          height: 48,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.primary),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(7),
                            child: buildAppImage(_attachedPhotoPath!, fit: BoxFit.cover),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 44,
                        height: 44,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.add_a_photo_outlined,
                          color: AppTheme.primary,
                          size: 22,
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _attachedPhotoPath != null
                                ? 'Foto Kerusakan Terlampir'
                                : 'Lampirkan Foto Kerusakan',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _attachedPhotoPath != null
                                ? 'Sumber: $_photoSourceName (Ketuk untuk zoom)'
                                : 'Pilih dari Kamera atau Galeri ponsel',
                            style: TextStyle(
                              fontSize: 11,
                              color: _attachedPhotoPath != null
                                  ? AppTheme.primary
                                  : AppTheme.textSecondary,
                              fontWeight: _attachedPhotoPath != null ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_attachedPhotoPath != null) ...[
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20, color: AppTheme.primary),
                        tooltip: 'Ganti Foto',
                        onPressed: _pickPhoto,
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20, color: AppTheme.urgentRed),
                        tooltip: 'Hapus Foto',
                        onPressed: () => setState(() {
                          _attachedPhotoPath = null;
                          _photoSourceName = null;
                        }),
                      ),
                    ] else
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.add_photo_alternate_rounded, size: 16),
                        label: const Text('Pilih Foto', style: TextStyle(fontSize: 12)),
                        onPressed: _pickPhoto,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Kirim Laporan Kerusakan'),
                onPressed: _submitReport,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
