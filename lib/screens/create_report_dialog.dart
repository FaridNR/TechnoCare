import 'package:flutter/material.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import 'report_detail_screen.dart';

class CreateReportScreen extends StatefulWidget {
  final FacilityRepository repository;

  const CreateReportScreen({super.key, required this.repository});

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();

  // State Pilihan
  FacilityCategory? _selectedCategory;
  String _selectedBuilding = FacilityMockData.universityLocations.keys.first;
  late int _selectedFloor;
  late String _selectedRoom;

  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  ReportPriority _selectedPriority = ReportPriority.sedang;
  bool _hasPhotoAttached = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = FacilityMockData.categories.first;
    _updateFloorsAndRooms();
  }

  void _updateFloorsAndRooms() {
    final floors = FacilityMockData.universityLocations[_selectedBuilding]!.keys.toList()..sort();
    _selectedFloor = floors.first;
    final rooms = FacilityMockData.universityLocations[_selectedBuilding]![_selectedFloor]!;
    _selectedRoom = rooms.first;
  }

  void _onBuildingChanged(String? newBuilding) {
    if (newBuilding != null && newBuilding != _selectedBuilding) {
      setState(() {
        _selectedBuilding = newBuilding;
        _updateFloorsAndRooms();
      });
    }
  }

  void _onFloorChanged(int? newFloor) {
    if (newFloor != null && newFloor != _selectedFloor) {
      setState(() {
        _selectedFloor = newFloor;
        final rooms = FacilityMockData.universityLocations[_selectedBuilding]![_selectedFloor]!;
        _selectedRoom = rooms.first;
      });
    }
  }

  void _submitReport() {
    if (_formKey.currentState!.validate() && _selectedCategory != null) {
      final report = widget.repository.createReport(
        categoryId: _selectedCategory!.id,
        categoryName: _selectedCategory!.name,
        building: _selectedBuilding,
        floor: _selectedFloor,
        room: _selectedRoom,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        priority: _selectedPriority,
        photos: _hasPhotoAttached ? ['assets/images/sample_report.jpg'] : [],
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
                'Laporan kerusakan di ${report.room} telah masuk ke sistem unit sarana-prasarana Universitas Mulia dengan status Dilaporkan.',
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
                    const Icon(Icons.timer_outlined, size: 16, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Target mulai diproses: ${_selectedPriority.label}',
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
    // Cari apakah ada laporan serupa aktif di lokasi dan kategori ini (FR-06)
    final similarReports = _selectedCategory == null
        ? <FacilityReport>[]
        : widget.repository.findSimilarActiveReports(
            building: _selectedBuilding,
            room: _selectedRoom,
            categoryId: _selectedCategory!.id,
          );

    final floors = FacilityMockData.universityLocations[_selectedBuilding]!.keys.toList()..sort();
    final rooms = FacilityMockData.universityLocations[_selectedBuilding]![_selectedFloor]!;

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
              // Langkah 1: Kategori Fasilitas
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

              // Langkah 2: Lokasi Bertingkat Universitas Mulia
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
                initialValue: _selectedBuilding,
                items: FacilityMockData.universityLocations.keys.map((bldg) {
                  return DropdownMenuItem(
                    value: bldg,
                    child: Text(bldg, overflow: TextOverflow.ellipsis, maxLines: 1),
                  );
                }).toList(),
                onChanged: _onBuildingChanged,
              ),
              const SizedBox(height: 10),

              // Baris Lantai dan Ruangan
              Row(
                children: [
                  // Lantai
                  SizedBox(
                    width: 100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Lantai', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _selectedFloor,
                          items: floors.map((f) {
                            return DropdownMenuItem(
                              value: f,
                              child: Text('Lt. $f', overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: _onFloorChanged,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Ruangan
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Ruangan / Area', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedRoom,
                          items: rooms.map((rm) {
                            return DropdownMenuItem(
                              value: rm,
                              child: Text(rm, overflow: TextOverflow.ellipsis, maxLines: 1),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedRoom = val);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Deteksi Laporan Serupa (FR-06 Anti-Duplikasi)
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
                              'Kendala Serupa Sudah Dilaporkan di Ruangan Ini',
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
                        'Laporan "${similarReports.first.title}" (${similarReports.first.code}) sedang berstatus ${similarReports.first.status.label}. Kamu tidak perlu membuat laporan dobel.',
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
                                content: Text('Dukungan kamu untuk ${similarReports.first.code} berhasil ditambahkan!'),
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

              // Langkah 3: Detail Kerusakan & Foto
              const Text(
                '3. Detail Kerusakan Fasilitas',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),

              // Judul Singkat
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

              // Deskripsi
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Lengkap',
                  hintText: 'Jelaskan letak persis kerusakan atau gejala yang dialami...',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Deskripsi kerusakan wajib diisi' : null,
              ),
              const SizedBox(height: 12),

              // Prioritas Darurat / Tinggi / Sedang / Rendah
              const Text('Estimasi Urgensi Kendala', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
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

              // Unggah Foto (Mock sesuai PRD maks 3 foto 5 MB)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      _hasPhotoAttached ? Icons.image : Icons.add_a_photo_outlined,
                      color: _hasPhotoAttached ? AppTheme.primary : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _hasPhotoAttached ? 'Foto Kerusakan Terlampir' : 'Lampirkan Foto Kerusakan',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            _hasPhotoAttached ? '1 foto dipilih (sample_report.jpg)' : 'Maks. 3 foto (JPG/PNG, maks 5 MB)',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _hasPhotoAttached = !_hasPhotoAttached);
                      },
                      child: Text(_hasPhotoAttached ? 'Hapus' : 'Pilih Foto'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Tombol Kirim Laporan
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
