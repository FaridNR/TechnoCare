import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/care_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CampusCareApp());
}

class CampusCareApp extends StatelessWidget {
  const CampusCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusCare UM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  // Initial demo incident reports for realistic tracking
  final List<IncidentReport> _reports = [
    IncidentReport(
      id: 'LAP-001',
      category: 'Fasilitas & Keamanan',
      description: 'Lampu penerangan area parkir barat gedung utama padam.',
      location: 'Parkir Barat, Kampus Utama UM',
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      isAnonymous: false,
      status: 'Sedang Ditindaklanjuti',
    ),
  ];

  void _addNewReport(IncidentReport report) {
    setState(() {
      _reports.insert(0, report);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            onNavigateToTab: (index) => setState(() => _currentIndex = index),
          ),
          const ServicesScreen(),
          ReportScreen(
            existingReports: _reports,
            onSubmitReport: _addNewReport,
          ),
          const EmergencyContactsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppTheme.primary),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services, color: AppTheme.primary),
            label: 'Layanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment, color: AppTheme.primary),
            label: 'Lapor',
          ),
          NavigationDestination(
            icon: Icon(Icons.emergency_outlined),
            selectedIcon: Icon(Icons.emergency, color: AppTheme.urgentRed),
            label: 'Darurat',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 1. HOME SCREEN
// ==========================================
class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateToTab;

  const HomeScreen({super.key, required this.onNavigateToTab});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CampusCare',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            Text(
              'Universitas Mulia Balikpapan',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary.withValues(alpha: 0.9),
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_outlined),
            tooltip: 'Notifikasi',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Belum ada notifikasi baru hari ini.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Emergency Banner
            Card(
              color: AppTheme.urgentContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: AppTheme.urgentRed.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.urgentRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Butuh Bantuan Darurat?',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.urgentRed,
                                ),
                              ),
                              Text(
                                'Hubungi tim keamanan atau satgas kampus segera.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.urgentRed,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.phone_in_talk, size: 16),
                        label: const Text(
                          'Panggil Satgas Darurat',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () => onNavigateToTab(3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Operational Status Cards
            const Text(
              'Status Layanan Kampus',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildStatusPill(
                    label: 'Posko Medis',
                    status: 'Buka (08.00 - 17.00)',
                    isActive: true,
                    icon: Icons.local_hospital_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatusPill(
                    label: 'Satgas PPKS',
                    status: 'Siaga 24 Jam',
                    isActive: true,
                    icon: Icons.verified_user_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Quick Service Actions
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Akses Cepat Layanan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onNavigateToTab(1),
                  child: const Text('Lihat Semua'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildQuickActionTile(
              context: context,
              icon: Icons.psychology_outlined,
              title: 'Bimbingan & Konseling Mahasiswa',
              subtitle: 'Konsultasi privat bersama konselor akademik & psikolog kampus.',
              badge: 'Tersedia',
              badgeColor: AppTheme.primary,
              badgeBg: AppTheme.primaryContainer,
              onTap: () => onNavigateToTab(1),
            ),
            const SizedBox(height: 10),
            _buildQuickActionTile(
              context: context,
              icon: Icons.shield_outlined,
              title: 'Lapor Insiden atau Kendala',
              subtitle: 'Laporkan kejadian di lingkungan kampus secara aman & rahasia.',
              badge: 'Aman & Rahasia',
              badgeColor: AppTheme.secondary,
              badgeBg: AppTheme.primaryContainer,
              onTap: () => onNavigateToTab(2),
            ),
            const SizedBox(height: 24),

            // Health & Wellbeing Tips Card
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb_outline, color: AppTheme.accent, size: 22),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Catatan Kesejahteraan Mahasiswa',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Jika kamu sedang merasa kewalahan dengan beban kuliah atau tugas akhir, pintu konseling kampus selalu terbuka tanpa penghakiman.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill({
    required String label,
    required String status,
    required bool isActive,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isActive ? AppTheme.primary : AppTheme.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    color: isActive ? AppTheme.primary : AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required Color badgeBg,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. SERVICES SCREEN
// ==========================================
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  ServiceCategory? _selectedCategory;

  final List<CareService> _services = const [
    CareService(
      id: 'SRV-01',
      title: 'Konseling Kesehatan Mental & Psikologi',
      category: ServiceCategory.konseling,
      description: 'Layanan bimbingan pribadi secara tatap muka atau daring bersama konselor berpengalaman untuk mahasiswa.',
      icon: Icons.self_improvement,
      location: 'Gedung Rektorat Lt. 2, Ruang Konseling',
      operatingHours: 'Senin - Jumat: 09.00 - 16.00 WITA',
    ),
    CareService(
      id: 'SRV-02',
      title: 'Posko Pertolongan Pertama & Poliklinik',
      category: ServiceCategory.kesehatan,
      description: 'Pemeriksaan tensi darah, penanganan awal keluhan fisik ringan, dan rujukan fasilitas kesehatan mitra.',
      icon: Icons.medical_services_outlined,
      location: 'Gedung Cheng Ho Lt. 1 (Sebelah Keamanan)',
      operatingHours: 'Senin - Sabtu: 08.00 - 17.00 WITA',
    ),
    CareService(
      id: 'SRV-03',
      title: 'Satuan Tugas PPKS (Pencegahan Kekerasan Seksual)',
      category: ServiceCategory.advokasi,
      description: 'Pendampingan korban, advokasi hak mahasiswa, dan penanganan laporan kekerasan seksual berbasis kampus yang independen.',
      icon: Icons.verified_user_outlined,
      location: 'Sekretariat Satgas PPKS UM (Ruang Tertutup)',
      operatingHours: 'Siaga Daring 24 Jam',
    ),
    CareService(
      id: 'SRV-04',
      title: 'Keamanan Kampus & Penanganan Kehilangan',
      category: ServiceCategory.keamanan,
      description: 'Pencatatan barang tertinggal, pengawasan CCTV area parkir dan laboratorium, serta patroli kampus.',
      icon: Icons.security,
      location: 'Pos Keamanan Gerbang Utama & Gerbang Barat',
      operatingHours: '24 Jam Non-Stop',
    ),
  ];

  void _showBookingSheet(BuildContext context, CareService service) {
    final nameController = TextEditingController();
    final nimController = TextEditingController();
    final noteController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daftar: ${service.categoryLabel}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          if (Navigator.canPop(bottomSheetContext)) {
                            Navigator.pop(bottomSheetContext);
                          }
                        },
                      ),
                    ],
                  ),
                  Text(
                    service.title,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      hintText: 'Masukkan nama kamu',
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nimController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'NIM Mahasiswa',
                      hintText: 'Contoh: 2411001',
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'NIM wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Kebutuhan Singkat (Opsional)',
                      hintText: 'Tuliskan topik konsultasi atau keluhan',
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        if (Navigator.canPop(bottomSheetContext)) {
                          Navigator.pop(bottomSheetContext);
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppTheme.primary,
                            content: Text(
                              'Pendaftaran untuk ${service.title} berhasil diterima. Petugas akan menghubungi via WhatsApp/Email.',
                            ),
                            duration: const Duration(seconds: 4),
                          ),
                        );
                      }
                    },
                    child: const Text('Kirim Pengajuan Konsultasi'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedCategory == null
        ? _services
        : _services.where((s) => s.category == _selectedCategory).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Layanan & Pendampingan'),
      ),
      body: Column(
        children: [
          // Filter Chips Horizontal Scroll
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua Layanan'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                ...ServiceCategory.values.map((cat) {
                  final label = CareService(
                    id: '',
                    title: '',
                    category: cat,
                    description: '',
                    icon: Icons.circle,
                    location: '',
                    operatingHours: '',
                  ).categoryLabel;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _selectedCategory == cat,
                      onSelected: (val) => setState(() {
                        _selectedCategory = val ? cat : null;
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.border),

          // Service List View
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final srv = filtered[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(srv.icon, color: AppTheme.primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    srv.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    srv.categoryLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          srv.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.place_outlined, size: 14, color: AppTheme.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                srv.location,
                                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.access_time, size: 14, color: AppTheme.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                srv.operatingHours,
                                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 40,
                          child: ElevatedButton(
                            onPressed: () => _showBookingSheet(context, srv),
                            child: const Text('Buat Janji Temu / Konsultasi'),
                          ),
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
  }
}

// ==========================================
// 3. REPORT INCIDENT SCREEN
// ==========================================
class ReportScreen extends StatefulWidget {
  final List<IncidentReport> existingReports;
  final ValueChanged<IncidentReport> onSubmitReport;

  const ReportScreen({
    super.key,
    required this.existingReports,
    required this.onSubmitReport,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descController = TextEditingController();
  final _locController = TextEditingController();

  final List<String> _categories = [
    'Pelecehan / Perilaku Tidak Pantas (PPKS)',
    'Keamanan & Ketertiban Kampus',
    'Kerusakan Fasilitas atau Bahaya Fisik',
    'Darurat Medis / Kesehatan',
    'Kehilangan Barang',
  ];

  late String _selectedCategory;
  bool _isAnonymous = true;

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categories.first;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final report = IncidentReport(
        id: 'LAP-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        category: _selectedCategory,
        description: _descController.text.trim(),
        location: _locController.text.trim(),
        timestamp: DateTime.now(),
        isAnonymous: _isAnonymous,
        status: 'Laporan Diterima',
      );

      widget.onSubmitReport(report);
      _descController.clear();
      _locController.clear();

      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Laporan Berhasil Terkirim'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ID Tiket: ${report.id}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Laporan kamu telah diteruskan ke pihak berwenang kampus dengan status ${_isAnonymous ? "Anonim (Privasi Terjaga)" : "Terverifikasi"}.',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (Navigator.canPop(dialogCtx)) {
                  Navigator.pop(dialogCtx);
                }
              },
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lapor Insiden Kampus'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Header Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline, color: AppTheme.primary, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Privasi dan identitas pelapor dilindungi sepenuhnya oleh kode etik Universitas Mulia.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kategori Laporan',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedCategory,
                    items: _categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              c,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedCategory = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Lokasi Kejadian',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _locController,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Lab Jaringan Lt. 2, Gedung Utama',
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Lokasi wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Detail Keterangan',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _descController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Jelaskan kronologi atau situasi secara singkat dan jelas...',
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Keterangan wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),

                  // Anonymity Toggle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kirim Sebagai Anonim',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Nama dan NIM kamu tidak akan dicantumkan.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: _isAnonymous,
                          activeThumbColor: AppTheme.primary,
                          activeTrackColor: AppTheme.primaryContainer,
                          onChanged: (val) => setState(() => _isAnonymous = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Kirim Laporan'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Recent Reports List
            const Text(
              'Riwayat Laporan Kamu',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (widget.existingReports.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    'Belum ada riwayat laporan yang dikirim.',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ),
              )
            else
              ...widget.existingReports.map(
                (rep) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                rep.id,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                rep.status,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          rep.category,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rep.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                rep.location,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 4. EMERGENCY CONTACTS SCREEN
// ==========================================
class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  final List<EmergencyContact> _contacts = const [
    EmergencyContact(
      id: 'EMG-01',
      name: 'Pos Pengamanan & Satpam UM',
      department: 'Keamanan Kampus 24 Jam',
      phone: '0542-760123',
      location: 'Posko Gerbang Utama Kampus Mulia',
      isUrgent: true,
    ),
    EmergencyContact(
      id: 'EMG-02',
      name: 'Hotline Satgas PPKS Kampus',
      department: 'Advokasi & Perlindungan Korban',
      phone: '0812-5555-8899',
      location: 'Sekretariat Satgas PPKS',
      isUrgent: true,
    ),
    EmergencyContact(
      id: 'EMG-03',
      name: 'Unit Pelayanan Medis / Poliklinik',
      department: 'Pertolongan Pertama Mahasiswa',
      phone: '0813-4444-1122',
      location: 'Gedung Cheng Ho Lt. 1',
    ),
    EmergencyContact(
      id: 'EMG-04',
      name: 'PSC 119 Kota Balikpapan',
      department: 'Ambulans & Gawat Darurat Kota',
      phone: '119',
      location: 'Dinas Kesehatan Balikpapan',
      isUrgent: true,
    ),
  ];

  void _handleContactAction(BuildContext context, EmergencyContact contact) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              contact.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              contact.department,
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    contact.phone,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20),
                    tooltip: 'Salin Nomor',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: contact.phone));
                      if (Navigator.canPop(sheetCtx)) {
                        Navigator.pop(sheetCtx);
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Nomor ${contact.phone} disalin ke papan klip!'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: contact.isUrgent ? AppTheme.urgentRed : AppTheme.primary,
              ),
              icon: const Icon(Icons.phone),
              label: Text('Hubungi ${contact.phone}'),
              onPressed: () {
                if (Navigator.canPop(sheetCtx)) {
                  Navigator.pop(sheetCtx);
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Melakukan panggilan ke ${contact.phone}...'),
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kontak Tanggap Darurat'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _contacts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final c = _contacts[index];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.isUrgent ? AppTheme.urgentContainer : AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  c.isUrgent ? Icons.emergency : Icons.phone_in_talk,
                  color: c.isUrgent ? AppTheme.urgentRed : AppTheme.primary,
                  size: 22,
                ),
              ),
              title: Text(
                c.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    c.department,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.phone,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: c.isUrgent ? AppTheme.urgentRed : AppTheme.primary,
                    ),
                  ),
                ],
              ),
              trailing: const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
              onTap: () => _handleContactAction(context, c),
            ),
          );
        },
      ),
    );
  }
}
