import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';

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
    final passwordController = TextEditingController();
    bool obscurePassword = true;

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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                          helperText: isEdit ? 'NIM tidak dapat diubah' : 'NIM akan menjadi password awal akun',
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
                      const SizedBox(height: 14),

                      if (isEdit) ...[
                        const Divider(height: 24),
                        const Text(
                          'Ubah Password (Lupa Password)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ketik password baru jika mahasiswa lupa password akunnya. Biarkan kosong jika tidak ingin mengubah.',
                          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: passwordController,
                          obscureText: obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password Baru (Opsional)',
                            hintText: 'Masukkan password baru',
                            prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                            suffixIcon: IconButton(
                              icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                              onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                            ),
                          ),
                        ),
                      ],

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
                                  'Mahasiswa dapat langsung login dengan NIM (password awal: NIM).',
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
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryDark),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      if (isEdit) {
                        final newPass = passwordController.text.trim();
                        widget.repository.updateStudent(
                          id: existingStudent.id,
                          name: nameController.text.trim(),
                          kelas: kelasController.text.trim(),
                          prodi: selectedProdi,
                          newPassword: newPass.isNotEmpty ? newPass : null,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(newPass.isNotEmpty
                                ? 'Data dan password baru ${nameController.text} berhasil disimpan!'
                                : 'Data mahasiswa berhasil diperbarui.'),
                            behavior: SnackBarBehavior.floating,
                          ),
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
                            SnackBar(
                              content: Text('Mahasiswa ${nameController.text} berhasil ditambahkan!'),
                              behavior: SnackBarBehavior.floating,
                            ),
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

  void _showChangePasswordDialog(AppUser student) {
    final passController = TextEditingController();
    bool obscure = true;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.lock_reset_rounded, color: AppTheme.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Ganti Password', style: const TextStyle(fontSize: 16)),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mahasiswa: ${student.name} (${student.nim})',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ganti password akun jika mahasiswa lupa password.',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: passController,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'Password Baru',
                    hintText: 'Masukkan password baru',
                    prefixIcon: const Icon(Icons.password_rounded, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, size: 20),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Password baru wajib diisi';
                    }
                    if (val.trim().length < 4) {
                      return 'Password minimal 4 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryDark,
                    side: const BorderSide(color: AppTheme.primary),
                    minimumSize: const Size.fromHeight(40),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: Text('Reset ke NIM (${student.nim})'),
                  onPressed: () {
                    if (student.nim != null) {
                      passController.text = student.nim!;
                    }
                  },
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
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryDark),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  final newPass = passController.text.trim();
                  final ok = widget.repository.setStudentPassword(student.id, newPass);
                  if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Password untuk ${student.name} berhasil diganti!'
                          : 'Gagal memperbarui password.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Simpan Password'),
            ),
          ],
        ),
      ),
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
                  child: const Icon(Icons.people_alt_rounded, color: AppTheme.primaryDark, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kelola Data Mahasiswa',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        'Sistem Autentikasi & Akun Pelapor UM',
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
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add_alt_1, color: AppTheme.primaryDark),
                tooltip: 'Tambah Mahasiswa',
                onPressed: () => _showAddOrEditStudentDialog(),
              ),
            ],
          ),
          body: CampusBackground(
            child: Column(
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
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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

                    // Header Jumlah & Status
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
                            'Password = NIM',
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
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryContainer,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFA7F3D0)),
                                ),
                                child: const Icon(Icons.person_search_rounded, size: 32, color: AppTheme.primaryDark),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Tidak Ada Data Mahasiswa yang Cocok',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Periksa kembali ejaan nama, NIM, atau kelas yang kamu cari.',
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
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
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(color: AppTheme.border, width: 1.2),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryContainer,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: const Color(0xFFA7F3D0), width: 1.5),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      student.name.isNotEmpty ? student.name[0] : 'M',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 17,
                                        color: AppTheme.primaryDark,
                                      ),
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
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          student.prodi ?? "S1 Informatika",
                                          style: const TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (action) {
                                      if (action == 'edit') {
                                        _showAddOrEditStudentDialog(student);
                                      } else if (action == 'change_password' || action == 'reset') {
                                        _showChangePasswordDialog(student);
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
                                            Text('Edit Akun & Profil'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'change_password',
                                        child: Row(
                                          children: [
                                            Icon(Icons.lock_reset, size: 18, color: AppTheme.primaryDark),
                                            SizedBox(width: 8),
                                            Text('Ganti Password (Lupa)'),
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
        ),
        floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.primaryDark,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            icon: const Icon(Icons.add),
            label: const Text('Input Mahasiswa', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => _showAddOrEditStudentDialog(),
          ),
        );
      },
    );
  }
}
