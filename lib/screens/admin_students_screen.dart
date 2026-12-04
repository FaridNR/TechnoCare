import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  int _selectedRoleTab = 0; // 0: Mahasiswa, 1: Teknisi

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddOrEditStudentDialog([AppUser? existingStudent]) {
    final isEdit = existingStudent != null;
    final nameController = TextEditingController(text: existingStudent?.name ?? '');
    final nimController = TextEditingController(text: existingStudent?.nim ?? '');
    final prodiController = TextEditingController(text: existingStudent?.prodi ?? 'S1 Informatika');
    final passwordController = TextEditingController();
    bool obscurePassword = true;
    bool isSaving = false;

    final formKey = GlobalKey<FormState>();

    final List<String> prodiList = [
      'S1 Informatika',
      'S1 Sistem Informasi',
      'S1 Teknologi Informasi',
      'S1 Desain Komunikasi Visual',
      'S1 Manajemen',
      'S1 Akuntansi',
      'S1 Farmasi',
      'S1 PG-PAUD',
      'S1 Hukum',
      'S1 Teknik Industri',
      'S1 Teknik Sipil',
      'S1 Teknologi Pangan dan Hasil Pertanian',
    ];

    final currentProdi = prodiController.text.trim();
    if (currentProdi.isNotEmpty && !prodiList.contains(currentProdi)) {
      prodiList.insert(0, currentProdi);
    }
    String selectedProdi = currentProdi.isNotEmpty ? currentProdi : prodiList.first;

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
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          hintText: 'Contoh: Farid Noor Rahman',
                          counterText: '',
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
                        maxLength: 20,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          labelText: 'NIM Mahasiswa',
                          hintText: 'Contoh: 2411001',
                          counterText: '',
                          helperText: isEdit ? 'NIM tidak dapat diubah' : 'NIM akan menjadi password awal akun',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'NIM wajib diisi';
                          }
                          if (!isEdit && val.trim().length < 6) {
                            return 'NIM minimal 6 digit karena dipakai sebagai password awal';
                          }
                          if (!isEdit && widget.repository.students.any((s) => s.nim == val.trim())) {
                            return 'NIM ini sudah terdaftar';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Program Studi Dropdown
                      const Text('Program Studi (Prodi)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      StyledDropdownFormField<String>(
                        value: selectedProdi,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.school_outlined, size: 20, color: AppTheme.primaryDark),
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        items: prodiList.map((p) {
                          return AppDropdownItem(value: p, label: p);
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
                            hintText: 'Minimal 6 karakter jika diisi',
                            prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                            suffixIcon: IconButton(
                              tooltip: obscurePassword ? 'Tampilkan password' : 'Sembunyikan password',
                              icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                              onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                            ),
                          ),
                          validator: (val) {
                            if (val != null && val.trim().isNotEmpty && val.trim().length < 6) {
                              return 'Password baru minimal 6 karakter';
                            }
                            return null;
                          },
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
                  onPressed: isSaving ? null : () async {
                    if (formKey.currentState!.validate()) {
                      if (isEdit) {
                        final newPass = passwordController.text.trim();
                        widget.repository.updateStudent(
                          id: existingStudent.id,
                          name: nameController.text.trim(),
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
                        setDialogState(() => isSaving = true);
                        final success = await widget.repository.addStudent(
                          name: nameController.text.trim(),
                          nim: nimController.text.trim(),
                          prodi: selectedProdi,
                        );
                        if (!context.mounted || !dialogCtx.mounted) return;
                        setDialogState(() => isSaving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(success
                                ? 'Mahasiswa ${nameController.text} berhasil ditambahkan!'
                                : widget.repository.lastDbError ?? 'Mahasiswa gagal ditambahkan.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        if (!success) return;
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

  void _showAddOrEditTechnicianDialog([AppUser? existingTech]) {
    final isEdit = existingTech != null;
    final nameController = TextEditingController(text: existingTech?.name ?? '');
    final idController = TextEditingController(text: existingTech?.username ?? '');
    final passwordController = TextEditingController();
    bool obscurePassword = true;
    bool isSaving = false;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(isEdit ? 'Edit Akun Teknisi' : 'Tambah Teknisi Baru'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: nameController,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          hintText: 'Contoh: Hendra Saputra',
                          counterText: '',
                        ),
                        validator: (val) =>
                            (val == null || val.trim().isEmpty) ? 'Nama wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: idController,
                        enabled: !isEdit,
                        keyboardType: TextInputType.number,
                        maxLength: 20,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          labelText: 'ID / NIP Teknisi',
                          hintText: 'Contoh: 556677',
                          counterText: '',
                          helperText: isEdit
                              ? 'ID Teknisi tidak dapat diubah'
                              : 'ID Teknisi akan menjadi password awal akun',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'ID Teknisi wajib diisi';
                          }
                          final trimmed = val.trim();
                          if (!isEdit && trimmed.length < 6) {
                            return 'ID minimal 6 digit karena dipakai sebagai password awal';
                          }
                          if (!isEdit &&
                              widget.repository.allUsers.any(
                                (u) =>
                                    u.username.toLowerCase() == trimmed.toLowerCase() ||
                                    (u.nim != null &&
                                        u.nim!.toLowerCase() == trimmed.toLowerCase()),
                              )) {
                            return 'ID Teknisi sudah terdaftar';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      if (isEdit) ...[
                        const Text(
                          'Ubah Password (Isi jika perlu ganti)',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: passwordController,
                          obscureText: obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password Baru',
                            hintText: 'Minimal 6 karakter jika diisi',
                            prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                            suffixIcon: IconButton(
                              tooltip: obscurePassword ? 'Tampilkan password' : 'Sembunyikan password',
                              icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                              onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                            ),
                          ),
                          validator: (val) {
                            if (val != null && val.trim().isNotEmpty && val.trim().length < 6) {
                              return 'Password baru minimal 6 karakter';
                            }
                            return null;
                          },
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
                                  'Teknisi dapat langsung login memakai ID Teknisi (password awal: ID Teknisi).',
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
                  onPressed: isSaving ? null : () async {
                    if (formKey.currentState!.validate()) {
                      if (isEdit) {
                        final newPass = passwordController.text.trim();
                        widget.repository.updateTechnician(
                          id: existingTech.id,
                          name: nameController.text.trim(),
                          newPassword: newPass.isNotEmpty ? newPass : null,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(newPass.isNotEmpty
                                ? 'Data dan password baru ${nameController.text} berhasil disimpan!'
                                : 'Data teknisi berhasil diperbarui.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } else {
                        setDialogState(() => isSaving = true);
                        final success = await widget.repository.addTechnician(
                          name: nameController.text.trim(),
                          employeeId: idController.text.trim(),
                        );
                        if (!context.mounted || !dialogCtx.mounted) return;
                        setDialogState(() => isSaving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(success
                                ? 'Teknisi ${nameController.text} berhasil ditambahkan!'
                                : widget.repository.lastDbError ?? 'Teknisi gagal ditambahkan.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        if (!success) return;
                      }
                      if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                    }
                  },
                  child: Text(isEdit ? 'Simpan' : 'Tambah Teknisi'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showChangePasswordDialog(AppUser account) {
    final passController = TextEditingController();
    bool obscure = true;
    final formKey = GlobalKey<FormState>();
    final idLabel = account.isMahasiswa ? (account.nim ?? account.username) : account.username;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.lock_reset_rounded, color: AppTheme.primaryDark),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Ganti Password', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${account.isMahasiswa ? "Mahasiswa" : "Teknisi"}: ${account.name} ($idLabel)',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ganti password akun jika ${account.isMahasiswa ? "mahasiswa" : "teknisi"} lupa password.',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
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
                        tooltip: obscure ? 'Tampilkan password' : 'Sembunyikan password',
                        icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, size: 20),
                        onPressed: () => setDialogState(() => obscure = !obscure),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Password baru wajib diisi';
                      }
                      if (val.trim().length < 6) {
                        return 'Password minimal 6 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryDark,
                      side: const BorderSide(color: AppTheme.primary),
                      minimumSize: const Size.fromHeight(44),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(
                      account.isMahasiswa ? 'Reset ke NIM ($idLabel)' : 'Reset ke ID ($idLabel)',
                    ),
                    onPressed: () {
                      passController.text = idLabel;
                    },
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
                  final newPass = passController.text.trim();
                  final ok = widget.repository.setAccountPassword(account.id, newPass);
                  if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Password untuk ${account.name} berhasil diganti!'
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

  void _confirmDeleteAccount(AppUser account) {
    final isStudent = account.isMahasiswa;
    final idLabel = isStudent ? (account.nim ?? account.username) : account.username;
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isStudent ? 'Hapus Data Mahasiswa' : 'Hapus Akun Teknisi'),
        content: Text(
          'Hapus ${isStudent ? "mahasiswa" : "teknisi"} ${account.name} ($idLabel) dari sistem? Akun ini tidak akan dapat login lagi.',
        ),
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
              widget.repository.deleteAccount(account.id);
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${isStudent ? "Mahasiswa" : "Teknisi"} ${account.name} berhasil dihapus.'),
                ),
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
        final allStudents = widget.repository.students;
        final allTechnicians = widget.repository.technicians;
        final isStudentTab = _selectedRoleTab == 0;

        final accounts = (isStudentTab ? allStudents : allTechnicians).where((u) {
          if (_searchQuery.isEmpty) return true;
          final q = _searchQuery.toLowerCase();
          return u.name.toLowerCase().contains(q) ||
              u.username.toLowerCase().contains(q) ||
              (u.nim != null && u.nim!.toLowerCase().contains(q)) ||
              (u.prodi != null && u.prodi!.toLowerCase().contains(q));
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
                  child: Icon(
                    isStudentTab ? Icons.people_alt_rounded : Icons.engineering_rounded,
                    color: AppTheme.primaryDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isStudentTab ? 'Kelola Data Mahasiswa' : 'Kelola Akun Teknisi',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      const Text(
                        'Manajemen Akun Mahasiswa & Teknisi UM',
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
                tooltip: isStudentTab ? 'Tambah Mahasiswa' : 'Tambah Teknisi',
                onPressed: () {
                  if (isStudentTab) {
                    _showAddOrEditStudentDialog();
                  } else {
                    _showAddOrEditTechnicianDialog();
                  }
                },
              ),
            ],
          ),
          body: CampusBackground(
            child: Column(
              children: [
                // Sticky Header Bar Switcher Role + Pencarian
                Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(bottom: BorderSide(color: AppTheme.border, width: 1)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Segmented Switch: Mahasiswa vs Teknisi
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() {
                                  _selectedRoleTab = 0;
                                  _searchController.clear();
                                  _searchQuery = '';
                                }),
                                borderRadius: BorderRadius.circular(9),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: isStudentTab ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: isStudentTab
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.06),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Mahasiswa (${allStudents.length})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isStudentTab ? FontWeight.w800 : FontWeight.w600,
                                      color: isStudentTab ? AppTheme.primaryDark : AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() {
                                  _selectedRoleTab = 1;
                                  _searchController.clear();
                                  _searchQuery = '';
                                }),
                                borderRadius: BorderRadius.circular(9),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: !isStudentTab ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: !isStudentTab
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.06),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Teknisi (${allTechnicians.length})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: !isStudentTab ? FontWeight.w800 : FontWeight.w600,
                                      color: !isStudentTab ? AppTheme.primaryDark : AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Search Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search, size: 20),
                            hintText: isStudentTab
                                ? 'Cari nama, NIM, atau prodi...'
                                : 'Cari nama atau ID teknisi...',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Hapus pencarian',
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
                                isStudentTab
                                    ? 'Total: ${accounts.length} Mahasiswa'
                                    : 'Total: ${accounts.length} Teknisi',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isStudentTab ? 'Password = NIM' : 'Password Awal = ID Teknisi',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // List Akun (Mahasiswa / Teknisi)
                Expanded(
                  child: accounts.isEmpty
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
                                  child: Icon(
                                    isStudentTab ? Icons.person_search_rounded : Icons.engineering_outlined,
                                    size: 32,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  isStudentTab
                                      ? 'Tidak Ada Data Mahasiswa yang Cocok'
                                      : 'Tidak Ada Akun Teknisi yang Cocok',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isStudentTab
                                      ? 'Periksa kembali ejaan nama, NIM, atau prodi yang kamu cari.'
                                      : 'Tambahkan akun teknisi baru atau periksa kata kunci pencarian.',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
                          itemCount: accounts.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final account = accounts[idx];
                            final idText = account.isMahasiswa
                                ? 'NIM: ${account.nim ?? "-"}'
                                : 'ID: ${account.username}';
                            final deptText = account.isMahasiswa
                                ? (account.prodi ?? 'S1 Informatika')
                                : 'Teknisi Sarpras UM';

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
                                      child: account.isTeknisi
                                          ? const Icon(
                                              Icons.engineering_rounded,
                                              size: 22,
                                              color: AppTheme.primaryDark,
                                            )
                                          : Text(
                                              account.name.isNotEmpty ? account.name[0] : 'M',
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
                                            account.name,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            idText,
                                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            deptText,
                                            style: const TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      tooltip: account.isMahasiswa
                                          ? 'Menu aksi mahasiswa'
                                          : 'Menu aksi teknisi',
                                      onSelected: (action) {
                                        if (action == 'edit') {
                                          if (account.isMahasiswa) {
                                            _showAddOrEditStudentDialog(account);
                                          } else {
                                            _showAddOrEditTechnicianDialog(account);
                                          }
                                        } else if (action == 'change_password' || action == 'reset') {
                                          _showChangePasswordDialog(account);
                                        } else if (action == 'delete') {
                                          _confirmDeleteAccount(account);
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.edit_outlined, size: 18),
                                              SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  'Edit Akun & Profil',
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'change_password',
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.lock_reset, size: 18, color: AppTheme.primaryDark),
                                              SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  'Ganti Password (Lupa)',
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.delete_outline, size: 18, color: AppTheme.urgentRed),
                                              SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  'Hapus',
                                                  style: TextStyle(color: AppTheme.urgentRed),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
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
            label: Text(
              isStudentTab ? 'Input Mahasiswa' : 'Input Teknisi',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              if (isStudentTab) {
                _showAddOrEditStudentDialog();
              } else {
                _showAddOrEditTechnicianDialog();
              }
            },
          ),
        );
      },
    );
  }
}
