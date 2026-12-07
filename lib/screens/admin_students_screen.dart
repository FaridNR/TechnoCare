import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/facility_database.dart';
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
  int _selectedRoleTab = 0; // 0: Mahasiswa (Read-Only), 1: Teknisi (Kelola)

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddOrEditTechnicianDialog([AppUser? existingTech]) {
    final isEdit = existingTech != null;
    bool obscurePassword = true;
    bool isSaving = false;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return DialogControllerScope(
          initialTexts: [existingTech?.name ?? '', existingTech?.username ?? '', ''],
          builder: (_, controllers) {
            final nameController = controllers[0];
            final usernameController = controllers[1];
            final passwordController = controllers[2];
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
                          labelText: 'Nama Teknisi',
                          hintText: 'Contoh: Hendra Saputra',
                          counterText: '',
                        ),
                        validator: (val) =>
                            (val == null || val.trim().isEmpty) ? 'Nama teknisi wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: usernameController,
                        enabled: !isEdit,
                        keyboardType: TextInputType.text,
                        maxLength: 32,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._-]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Username Teknisi',
                          hintText: 'Contoh: teknisi2',
                          counterText: '',
                          helperText: isEdit
                              ? 'Username teknisi tidak dapat diubah'
                              : 'Huruf kecil atau angka tanpa spasi (mis. teknisi1, teknisi2)',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Username teknisi wajib diisi';
                          }
                          final trimmed = val.trim().toLowerCase();
                          if (!isEdit && trimmed.length < 3) {
                            return 'Username minimal 3 karakter';
                          }
                          if (!isEdit &&
                              widget.repository.allUsers.any(
                                (u) =>
                                    u.username.toLowerCase() == trimmed ||
                                    (u.nim != null && u.nim!.toLowerCase() == trimmed),
                              )) {
                            return 'Username teknisi sudah terdaftar';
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
                            hintText: 'Minimal $minPasswordLength karakter jika diisi',
                            prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                            suffixIcon: IconButton(
                              tooltip: obscurePassword ? 'Tampilkan password' : 'Sembunyikan password',
                              icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                              onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                            ),
                          ),
                          validator: (val) {
                            if (val != null && val.trim().isNotEmpty && val.trim().length < minPasswordLength) {
                              return 'Password baru minimal $minPasswordLength karakter';
                            }
                            return null;
                          },
                        ),
                      ] else ...[
                        TextFormField(
                          controller: passwordController,
                          obscureText: obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: 'Minimal $minPasswordLength karakter',
                            prefixIcon: const Icon(Icons.lock_outline, size: 20),
                            suffixIcon: IconButton(
                              tooltip: obscurePassword ? 'Tampilkan password' : 'Sembunyikan password',
                              icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                              onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Password wajib diisi';
                            }
                            if (val.trim().length < minPasswordLength) {
                              return 'Password minimal $minPasswordLength karakter';
                            }
                            return null;
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                        },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryDark),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (formKey.currentState!.validate()) {
                            final savedName = nameController.text.trim();
                            if (isEdit) {
                              final newPass = passwordController.text.trim();
                              final ok = widget.repository.updateTechnician(
                                id: existingTech.id,
                                name: savedName,
                                newPassword: newPass.isNotEmpty ? newPass : null,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: ok ? AppTheme.primary : AppTheme.urgentRed,
                                  content: Text(
                                    ok
                                        ? (newPass.isNotEmpty
                                            ? 'Data dan password baru $savedName berhasil disimpan!'
                                            : 'Data teknisi berhasil diperbarui.')
                                        : 'Gagal memperbarui data teknisi.',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              if (!ok) return;
                            } else {
                              widget.repository.clearDbError();
                              setDialogState(() => isSaving = true);
                              final success = await widget.repository.addTechnician(
                                name: savedName,
                                employeeId: usernameController.text.trim().toLowerCase(),
                                initialPassword: passwordController.text.trim(),
                              );
                              if (!context.mounted || !dialogCtx.mounted) return;
                              setDialogState(() => isSaving = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(success
                                      ? 'Teknisi $savedName berhasil ditambahkan!'
                                      : widget.repository.lastDbError ?? 'Teknisi gagal ditambahkan.'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              if (!success) return;
                            }
                            if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(isEdit ? 'Simpan' : 'Tambah Teknisi'),
                ),
              ],
            );
              },
            );
          },
        );
      },
    );
  }

  void _showChangePasswordDialog(AppUser account) {
    if (!account.isTeknisi) return;
    bool obscure = true;
    final formKey = GlobalKey<FormState>();
    final idLabel = account.username;

    showDialog(
      context: context,
      builder: (dialogCtx) => DialogControllerScope(
        initialTexts: const [''],
        builder: (_, controllers) {
          final passController = controllers[0];
          return StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.lock_reset_rounded, color: AppTheme.primaryDark),
              SizedBox(width: 8),
              Expanded(
                child: Text('Ganti Password Teknisi', style: TextStyle(fontSize: 16)),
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
                    'Teknisi: ${account.name} ($idLabel)',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Ganti password akun jika teknisi lupa password.',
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
                        tooltip: obscure ? 'Tampilkan password' : 'Sembunyikan password',
                        icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, size: 20),
                        onPressed: () => setDialogState(() => obscure = !obscure),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Password baru wajib diisi';
                      }
                      if (val.trim().length < minPasswordLength) {
                        return 'Password minimal $minPasswordLength karakter';
                      }
                      return null;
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
          );
        },
      ),
    );
  }

  void _confirmDeleteAccount(AppUser account) {
    if (!account.isTeknisi) return;
    final idLabel = account.username;
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hapus Akun Teknisi'),
        content: Text(
          'Hapus teknisi ${account.name} ($idLabel) dari sistem? Akun ini tidak akan dapat login lagi.',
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
                  content: Text('Teknisi ${account.name} berhasil dihapus.'),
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
              (u.prodi != null && u.prodi!.toLowerCase().contains(q)) ||
              (u.email != null && u.email!.toLowerCase().contains(q)) ||
              (u.phone != null && u.phone!.toLowerCase().contains(q));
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
                        isStudentTab ? 'Data Mahasiswa' : 'Kelola Akun Teknisi',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        isStudentTab
                            ? 'Daftar mahasiswa terdaftar (hanya lihat)'
                            : 'Tambah dan kelola akun teknisi UM',
                        style: const TextStyle(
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
            actions: isStudentTab
                ? null
                : [
                    IconButton(
                      icon: const Icon(Icons.person_add_alt_1, color: AppTheme.primaryDark),
                      tooltip: 'Tambah Teknisi',
                      onPressed: _showAddOrEditTechnicianDialog,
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
                                  constraints: const BoxConstraints(minHeight: 40),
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
                                  constraints: const BoxConstraints(minHeight: 40),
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
                                ? 'Cari nama, NIM, email, atau prodi...'
                                : 'Cari nama atau username teknisi...',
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
                              isStudentTab ? 'Hanya Lihat' : 'Dikelola Admin',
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
                  child: RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: widget.repository.refresh,
                    child: accounts.isEmpty
                        ? LayoutBuilder(
                            builder: (context, constraints) => SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                                child: Center(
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
                                      ? (_searchQuery.isEmpty
                                          ? 'Belum Ada Mahasiswa Terdaftar'
                                          : 'Tidak Ada Data Mahasiswa yang Cocok')
                                      : 'Tidak Ada Akun Teknisi yang Cocok',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isStudentTab
                                      ? (_searchQuery.isEmpty
                                          ? 'Mahasiswa yang mendaftar mandiri melalui halaman Sign Up akan muncul di sini.'
                                          : 'Periksa kembali ejaan nama, NIM, email, atau prodi yang kamu cari.')
                                      : 'Tambahkan akun teknisi baru atau periksa kata kunci pencarian.',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: ClampingScrollPhysics(),
                          ),
                          padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            isStudentTab ? 24 : 96,
                          ),
                          itemCount: accounts.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final account = accounts[idx];
                            final idText = account.isMahasiswa
                                ? 'NIM: ${account.nim ?? "-"}'
                                : 'Username: ${account.username}';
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
                                          if (account.isMahasiswa &&
                                              account.email != null &&
                                              account.email!.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                const Icon(Icons.mail_outline_rounded, size: 13, color: AppTheme.textSecondary),
                                                const SizedBox(width: 5),
                                                Expanded(
                                                  child: Text(
                                                    account.email!,
                                                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                          if (account.isMahasiswa &&
                                              account.phone != null &&
                                              account.phone!.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Row(
                                              children: [
                                                const Icon(Icons.phone_outlined, size: 13, color: AppTheme.textSecondary),
                                                const SizedBox(width: 5),
                                                Expanded(
                                                  child: Text(
                                                    account.phone!,
                                                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    if (account.isTeknisi)
                                      PopupMenuButton<String>(
                                        tooltip: 'Menu aksi teknisi',
                                        onSelected: (action) {
                                          if (action == 'edit') {
                                            _showAddOrEditTechnicianDialog(account);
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
                ),
              ],
            ),
          ),
          floatingActionButton: isStudentTab
              ? null
              : FloatingActionButton.extended(
                  backgroundColor: AppTheme.primaryDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Input Teknisi',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: _showAddOrEditTechnicianDialog,
                ),
        );
      },
    );
  }
}
