import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import 'create_report_dialog.dart';
import 'report_detail_screen.dart';

// ==========================================
// 1. BERANDA MAHASISWA
// ==========================================
class StudentHomeScreen extends StatelessWidget {
  final FacilityRepository repository;
  final ValueChanged<int> onNavigateToTab;

  const StudentHomeScreen({
    super.key,
    required this.repository,
    required this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final user = repository.currentUser;
        final reports = repository.reports;
        final myReports = reports.where((r) => r.reporterNim == (user?.nim ?? '')).toList();

        final needsConfirmation = myReports.where((r) => r.status == ReportStatus.diperbaiki).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Card Profil Mahasiswa & Kampus
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF15803D), Color(0xFF059669)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/logo_mulia.png',
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) => const Icon(Icons.school, color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'Mahasiswa Universitas Mulia',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'NIM: ${user?.nim ?? "-"} • ${user?.prodi ?? "S1 Informatika"} (${user?.kelas ?? "-"})',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Portal Monitoring Fasilitas Kampus Universitas Mulia',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tombol Utama Besar: Laporkan Kerusakan
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 1,
                  ),
                  icon: const Icon(Icons.add_circle_outline, size: 22),
                  label: const Text(
                    'Laporkan Kerusakan Fasilitas',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateReportScreen(repository: repository),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Banner Konfirmasi Diperbaiki jika ada
              if (needsConfirmation.isNotEmpty) ...[
                Card(
                  color: AppTheme.accent.withValues(alpha: 0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.4), width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.build_circle, color: AppTheme.accent, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${needsConfirmation.length} Laporan Telah Selesai Diperbaiki',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppTheme.accent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${needsConfirmation.first.title} (${needsConfirmation.first.code}). Silakan konfirmasi hasil pekerjaan teknisi.',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReportDetailScreen(
                                        reportId: needsConfirmation.first.id,
                                        repository: repository,
                                      ),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'Cek & Nilai Sekarang →',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Ringkasan Status Laporan Saya
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ringkasan Laporan Saya',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateToTab(1),
                    child: const Text('Buka Semua'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _buildStatTile(
                    label: 'Dilaporkan',
                    count: myReports.where((r) => r.status == ReportStatus.dilaporkan).length,
                    color: ReportStatus.dilaporkan.color,
                    bg: ReportStatus.dilaporkan.containerColor,
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Diproses',
                    count: myReports.where((r) => r.status == ReportStatus.diproses).length,
                    color: ReportStatus.diproses.color,
                    bg: ReportStatus.diproses.containerColor,
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Diperbaiki',
                    count: myReports.where((r) => r.status == ReportStatus.diperbaiki).length,
                    color: ReportStatus.diperbaiki.color,
                    bg: ReportStatus.diperbaiki.containerColor,
                  ),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    label: 'Selesai',
                    count: myReports.where((r) => r.status == ReportStatus.selesai).length,
                    color: ReportStatus.selesai.color,
                    bg: ReportStatus.selesai.containerColor,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Tingkat Urgensi Penanganan Sarpras (Tanpa Estimasi Waktu sesuai instruksi)
              const Text(
                'Tingkat Urgensi Penanganan Fasilitas',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _buildPriorityRow(
                        urgency: 'Darurat',
                        cases: 'Korsleting, kebocoran pipa utama, bahaya keselamatan fisik',
                        color: ReportPriority.darurat.color,
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildPriorityRow(
                        urgency: 'Tinggi',
                        cases: 'Proyektor mati saat kuliah, Wi-Fi kelas padam, lampu ruang ujian',
                        color: ReportPriority.tinggi.color,
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildPriorityRow(
                        urgency: 'Sedang',
                        cases: 'AC tidak dingin, kursi patah, stop kontak longgar',
                        color: ReportPriority.sedang.color,
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildPriorityRow(
                        urgency: 'Rendah',
                        cases: 'Kerusakan kosmetik ringan, cat dinding mengelupas, pintu seret',
                        color: ReportPriority.rendah.color,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatTile({
    required String label,
    required int count,
    required Color color,
    required Color bg,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityRow({
    required String urgency,
    required String cases,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                urgency,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                cases,
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 2. DAFTAR LAPORAN SAYA (FR-03)
// ==========================================
class StudentReportsListScreen extends StatefulWidget {
  final FacilityRepository repository;

  const StudentReportsListScreen({super.key, required this.repository});

  @override
  State<StudentReportsListScreen> createState() => _StudentReportsListScreenState();
}

class _StudentReportsListScreenState extends State<StudentReportsListScreen> {
  ReportStatus? _filterStatus;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final currentNim = widget.repository.currentUser?.nim ?? '';
        final allReports = widget.repository.reports;
        final myReports = allReports.where((r) {
          final isMine = r.reporterNim == currentNim;
          final matchStatus = _filterStatus == null || r.status == _filterStatus;
          final matchSearch = _searchQuery.isEmpty ||
              r.code.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.room.toLowerCase().contains(_searchQuery.toLowerCase());
          return isMine && matchStatus && matchSearch;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Laporan Saya'),
          ),
          body: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 20),
                    hintText: 'Cari kode laporan, judul, atau ruangan...',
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

              // Filter Status Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Status'),
                      selected: _filterStatus == null,
                      onSelected: (_) => setState(() => _filterStatus = null),
                    ),
                    const SizedBox(width: 8),
                    ...ReportStatus.values.map((st) {
                      final isSelected = _filterStatus == st;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(st.label),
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
              const Divider(height: 16, color: AppTheme.border),

              // Daftar Laporan
              Expanded(
                child: myReports.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inbox_outlined, size: 48, color: AppTheme.textSecondary.withValues(alpha: 0.5)),
                              const SizedBox(height: 12),
                              const Text(
                                'Tidak Ada Laporan yang Cocok',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Coba sesuaikan filter atau kata kunci pencarian.',
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: myReports.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final report = myReports[idx];
                          return Card(
                            child: InkWell(
                              onTap: () {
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
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            report.code,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: report.status.containerColor,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(report.status.icon, size: 12, color: report.status.color),
                                              const SizedBox(width: 4),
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
                                    const SizedBox(height: 8),
                                    Text(
                                      report.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      report.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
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
                                          _formatDate(report.createdAt),
                                          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                        ),
                                      ],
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
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Lapor Baru'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateReportScreen(repository: widget.repository),
                ),
              );
            },
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

// ==========================================
// 3. TAB PANDUAN PELAPORAN
// (Kontak cepat sarpras & teknisi telah dihapus sesuai instruksi)
// ==========================================
class StudentGuideScreen extends StatelessWidget {
  const StudentGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panduan Pelaporan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Alur Monitoring Fasilitas Kampus',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildWorkflowStep(
                    step: '1',
                    title: 'Dilaporkan',
                    desc: 'Mahasiswa memilih gedung dan mengisi deskripsi ruangan serta foto kendala.',
                    color: ReportStatus.dilaporkan.color,
                  ),
                  const Divider(height: 20, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '2',
                    title: 'Diproses',
                    desc: 'Admin sarpras memverifikasi laporan, menentukan tingkat urgensi, dan menugaskan teknisi.',
                    color: ReportStatus.diproses.color,
                  ),
                  const Divider(height: 20, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '3',
                    title: 'Diperbaiki',
                    desc: 'Teknisi menyelesaikan perbaikan fisik di lapangan dan menyertakan foto bukti pekerjaan.',
                    color: ReportStatus.diperbaiki.color,
                  ),
                  const Divider(height: 20, color: AppTheme.border),
                  _buildWorkflowStep(
                    step: '4',
                    title: 'Selesai',
                    desc: 'Mahasiswa mengonfirmasi perbaikan tuntas dan memberikan rating kepuasan (1-5 bintang).',
                    color: ReportStatus.selesai.color,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildWorkflowStep({
    required String step,
    required String title,
    required String desc,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Text(
            step,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
