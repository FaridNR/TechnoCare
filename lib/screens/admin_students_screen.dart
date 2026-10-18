import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';

class AdminStudentsScreen extends StatefulWidget {
  final FacilityRepository repository;

  const AdminStudentsScreen({super.key, required this.repository});

  @override
  State<AdminStudentsScreen> createState() => _AdminStudentsScreenState();
}

class _AdminStudentsScreenState extends State<AdminStudentsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  void _showAddOrEditStudentDialog([AppUser? existingStudent]) {
    final isEdit = existingStudent != null;
    final nameController = TextEditingController(text: existingStudent?.name ?? '');
    final nimController = TextEditingController(text: existingStudent?.nim ?? '');
    final kelasController = TextEditingController(text: existingStudent?.kelas ?? '');
    final prodiController = TextEditingController(text: existingStudent?.prodi ?? 'S1 Informatika');

    final formKey = GlobalKey<FormState>();

    final List<String> prodiList = [
      'S1 Informatika',
      'S1 Sistem Informasi',
      'S1 Teknologi Informasi',
      'S1 Manajemen',
      'S1 Akuntansi',
      'S1 Sastra Inggris',
      'D3 Manajemen Informatika',
    ];

    String selectedProdi = prodiList.contains(prodiController.text)
        ? prodiController.text
        : prodiList.first;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? 'Edit Data Mahasiswa' : 'Tambah Mahasiswa Baru'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama Lengkap
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          hintText: 'Contoh: Farid Noor Rahman',
                        ),
                        validator: (val) =>
                            (val == null || val.trim().isEmpty) ? 'Nama wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),

                      // NIM Mahasiswa
                      TextFormField(
                        controller: nimController,
                        enabled: !isEdit, // NIM tidak boleh diubah saat edit
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'NIM Mahasiswa',
                          hintText: 'Contoh: 2411001',
                          helperText: isEdit ? 'NIM tidak dapat diubah' : 'NIM akan menjadi password default akun',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'NIM wajib diisi';
                          }
                          if (!isEdit && widget.repository.students.any((s) => s.nim == val.trim())) {
                            return 'NIM ini sudah terdaftar';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Kelas
                      TextFormField(
                        controller: kelasController,
                        decoration: const InputDecoration(
                          labelText: 'Kelas Mahasiswa',
                          hintText: 'Contoh: IFB5J',
                        ),
                        validator: (val) =>
                            (val == null || val.trim().isEmpty) ? 'Kelas wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),

                      // Program Studi Dropdown
                      const Text('Program Studi (Prodi)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedProdi,
                        items: prodiList.map((p) {
                          return DropdownMenuItem(
                            value: p,
                            child: Text(p, overflow: TextOverflow.ellipsis, maxLines: 1),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedProdi = val);
                        },
                      ),
                      const SizedBox(height: 12),

                      if (!isEdit)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.vpn_key_outlined, size: 16, color: AppTheme.primary),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Mahasiswa dapat langsung login dengan Username = NIM dan Password = NIM.',
                                  style: TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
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
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      if (isEdit) {
                        widget.repository.updateStudent(
                          id: existingStudent.id,
                          name: nameController.text.trim(),
                          kelas: kelasController.text.trim(),
                          prodi: selectedProdi,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Data mahasiswa berhasil diperbarui.')),
                        );
                      } else {
                        final success = widget.repository.addStudent(
                          name: nameController.text.trim(),
                          nim: nimController.text.trim(),
                          kelas: kelasController.text.trim(),
                          prodi: selectedProdi,
                        );
                        if (success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Mahasiswa ${nameController.text} berhasil ditambahkan!')),
                          );
                        }
                      }
                      if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                    }
                  },
                  child: Text(isEdit ? 'Simpan' : 'Tambah Mahasiswa'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteStudent(AppUser student) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hapus Data Mahasiswa'),
        content: Text('Hapus mahasiswa ${student.name} (${student.nim}) dari sistem? Akun ini tidak akan dapat login lagi.'),
        actions: [
          TextButton(
            onPressed: () {
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
            },
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.urgentRed),
            onPressed: () {
              widget.repository.deleteStudent(student.id);
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Mahasiswa ${student.name} berhasil dihapus.')),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _confirmResetPassword(AppUser student) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Reset Password Mahasiswa'),
        content: Text('Reset password untuk ${student.name} kembali ke default NIM (${student.nim})?'),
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
              widget.repository.resetStudentPassword(student.id);
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Password ${student.name} telah direset ke ${student.nim}.')),
              );
            },
            child: const Text('Reset ke NIM'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final students = widget.repository.students.where((s) {
          if (_searchQuery.isEmpty) return true;
          final q = _searchQuery.toLowerCase();
          return s.name.toLowerCase().contains(q) ||
              (s.nim != null && s.nim!.toLowerCase().contains(q)) ||
              (s.kelas != null && s.kelas!.toLowerCase().contains(q)) ||
              (s.prodi != null && s.prodi!.toLowerCase().contains(q));
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Kelola Data Mahasiswa'),
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add_alt_1),
                tooltip: 'Tambah Mahasiswa',
                onPressed: () => _showAddOrEditStudentDialog(),
              ),
            ],
          ),
          body: Column(
            children: [
              // Sticky Header Bar Pencarian & Info Mahasiswa (Standby saat scroll)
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
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: 'Cari nama, NIM, kelas, atau prodi...',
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

                    // Header Jumlah
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total: ${students.length} Mahasiswa',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Password Default = NIM',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // List Mahasiswa
              Expanded(
                child: students.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada data mahasiswa yang cocok.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.all(16),
                        itemCount: students.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final student = students[idx];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppTheme.primaryContainer,
                                    child: Text(
                                      student.name.isNotEmpty ? student.name[0] : 'M',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          student.name,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'NIM: ${student.nim ?? "-"} • Kelas: ${student.kelas ?? "-"}',
                                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                        ),
                                        Text(
                                          student.prodi ?? "S1 Informatika",
                                          style: const TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (action) {
                                      if (action == 'edit') {
                                        _showAddOrEditStudentDialog(student);
                                      } else if (action == 'reset') {
                                        _confirmResetPassword(student);
                                      } else if (action == 'delete') {
                                        _confirmDeleteStudent(student);
                                      }
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit_outlined, size: 18),
                                            SizedBox(width: 8),
                                            Text('Edit Data'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'reset',
                                        child: Row(
                                          children: [
                                            Icon(Icons.lock_reset, size: 18),
                                            SizedBox(width: 8),
                                            Text('Reset Password'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete_outline, size: 18, color: AppTheme.urgentRed),
                                            SizedBox(width: 8),
                                            Text('Hapus', style: TextStyle(color: AppTheme.urgentRed)),
                                          ],
                                        ),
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
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Input Mahasiswa'),
            onPressed: () => _showAddOrEditStudentDialog(),
          ),
        );
      },
    );
  }
}
