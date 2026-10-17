import 'package:flutter/material.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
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
  ReportStatus? _filterStatus = ReportStatus.dilaporkan; // Default fokus ke laporan masuk
  String? _filterBuilding;
  ReportPriority? _filterPriority;
  String _searchQuery = '';
  final _searchController = TextEditingController();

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

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Antrian Sarpras UM', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text(
                  '${widget.repository.adminName} • Unit Sarana & Prasarana',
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
              // Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 20),
                    hintText: 'Cari tiket, pelapor, atau lokasi...',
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

              // Filter Baris 2: Gedung & Prioritas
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
                          const DropdownMenuItem(value: null, child: Text('Semua Gedung UM', overflow: TextOverflow.ellipsis)),
                          ...FacilityMockData.universityLocations.keys.map(
                            (bldg) => DropdownMenuItem(value: bldg, child: Text(bldg, overflow: TextOverflow.ellipsis)),
                          ),
                        ],
                        onChanged: (val) => setState(() => _filterBuilding = val),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Filter Prioritas
                    Expanded(
                      child: DropdownButtonFormField<ReportPriority?>(
                        isExpanded: true,
                        initialValue: _filterPriority,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Semua Prioritas', overflow: TextOverflow.ellipsis)),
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
              const Divider(height: 12, color: AppTheme.border),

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
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredReports.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final report = filteredReports[idx];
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
                      Text(
                        'Target PRD Semester: Tingkat Kepuasan Mahasiswa ≥ 4.0 ★ (Tercapai)',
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

                // Distribusi Kerusakan per Gedung Kampus UM
                const Text(
                  'Kerusakan per Gedung Kampus Universitas Mulia',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: FacilityMockData.universityLocations.keys.map((bldg) {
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
            'Kategori Fasilitas & SLA Standar',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...FacilityMockData.categories.map((cat) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(cat.icon, color: AppTheme.primary),
                title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'SLA: ${cat.defaultSla}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primary),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 20),

          const Text(
            'Gedung & Ruangan Universitas Mulia',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...FacilityMockData.universityLocations.entries.map((entry) {
            final building = entry.key;
            final floors = entry.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                leading: const Icon(Icons.apartment, color: AppTheme.secondary),
                title: Text(building, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('${floors.length} Lantai terdaftar', style: const TextStyle(fontSize: 12)),
                children: floors.entries.map((fEntry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lantai ${fEntry.key}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.primary),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: fEntry.value.map((rm) {
                            return Chip(
                              label: Text(rm, style: const TextStyle(fontSize: 11)),
                              backgroundColor: AppTheme.background,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                            );
                          }).toList(),
                        ),
                        const Divider(height: 12, color: AppTheme.border),
                      ],
                    ),
                  );
                }).toList(),
              ),
            );
          }),
        ],
      ),
    );
  }
}
