import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/facility_database.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';
import 'student_views.dart';

class ProfileScreen extends StatefulWidget {
  final FacilityRepository repository;

  const ProfileScreen({super.key, required this.repository});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppTheme.urgentRed : AppTheme.primaryDark,
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showEditProfileSheet(AppUser user) {
    if (!user.isMahasiswa) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditProfileSheet(
        repository: widget.repository,
        user: user,
        onSaved: () => _showSnackBar('Data diri berhasil diperbarui.'),
      ),
    );
  }

  void _showChangePasswordSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ChangePasswordSheet(
        repository: widget.repository,
        onSaved: () => _showSnackBar(
          'Password berhasil diperbarui! Gunakan password baru saat login berikutnya.',
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/logo_mulia.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.apartment_rounded,
                  size: 32,
                  color: AppTheme.primaryDark,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TechnoCare',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Versi 1.0.0',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aplikasi pelaporan dan pemantauan perbaikan fasilitas kampus secara terintegrasi bagi mahasiswa, admin sarpras, dan tim teknisi.',
              style: TextStyle(fontSize: 13, color: AppTheme.textPrimary, height: 1.45),
            ),
            SizedBox(height: 14),
            Text(
              'Unit Pengelola',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Sarana & Prasarana Universitas Mulia',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryDark,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
            },
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah kamu yakin ingin keluar dari sesi akun ini?'),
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
              if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
              widget.repository.logout();
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountSheet(AppUser user) {
    if (!user.isMahasiswa) return;
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _DeleteAccountSheet(
        repository: widget.repository,
        user: user,
        onDeleted: () {
          messenger.removeCurrentSnackBar();
          messenger.showSnackBar(
            const SnackBar(
              backgroundColor: AppTheme.primaryDark,
              content: Text('Akun mahasiswa kamu telah dihapus secara permanen.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  Widget _buildMenuTile({
    Key? key,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final iconBg = isDestructive ? const Color(0xFFFEE2E2) : AppTheme.primaryContainer;
    final iconColor = isDestructive ? AppTheme.urgentRed : AppTheme.primaryDark;
    final titleColor = isDestructive ? AppTheme.urgentRed : AppTheme.textPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final user = widget.repository.currentUser;
        if (user == null) {
          return const Center(child: Text('Belum login.'));
        }
        final hasVerifiedCampusEmail =
            user.isMahasiswa && user.email != null && isCampusStudentEmail(user.email!);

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
                    user.isMahasiswa
                        ? Icons.person_rounded
                        : (user.isTeknisi
                            ? Icons.engineering_rounded
                            : Icons.admin_panel_settings_rounded),
                    color: AppTheme.primaryDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Profil Pengguna',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        user.isMahasiswa
                            ? 'Akun Mahasiswa UM'
                            : (user.isTeknisi
                                ? 'Tim Teknisi Sarpras UM'
                                : 'Pengelola Sarpras UM'),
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
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: AppTheme.urgentRed),
                tooltip: 'Logout',
                onPressed: _confirmLogout,
              ),
            ],
          ),
          body: CampusBackground(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Kartu Identitas Profil
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: AppTheme.border, width: 1.2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: user.isMahasiswa
                                  ? AppTheme.primaryContainer
                                  : const Color(0xFFDCFCE7),
                              border: Border.all(
                                color: user.isMahasiswa
                                    ? const Color(0xFFA7F3D0)
                                    : AppTheme.primary,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                user.isMahasiswa
                                    ? Icons.person_rounded
                                    : (user.isTeknisi
                                        ? Icons.engineering_rounded
                                        : Icons.admin_panel_settings_rounded),
                                size: 32,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: user.isMahasiswa
                                            ? AppTheme.primaryContainer
                                            : AppTheme.primaryDark,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        user.isMahasiswa
                                            ? 'Mahasiswa Aktif'
                                            : (user.isTeknisi
                                                ? 'Teknisi Sarpras UM'
                                                : 'Admin Sarpras UM'),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: user.isMahasiswa
                                              ? AppTheme.primaryDark
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                    if (hasVerifiedCampusEmail)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDCFCE7),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: const Color(0xFF86EFAC)),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.verified_outlined,
                                              size: 12,
                                              color: AppTheme.primaryDark,
                                            ),
                                            SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                'Email Terverifikasi',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.primaryDark,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                if (user.isMahasiswa) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'NIM: ${user.nim ?? "-"}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    user.prodi ?? 'S1 Informatika',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  if (user.email != null && user.email!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      user.email!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  if (user.phone != null && user.phone!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Telp: ${user.phone!}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ] else ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Username: ${user.username}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 2. Pengaturan Akun
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Pengaturan Akun',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  Card(
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: AppTheme.border, width: 1.2),
                    ),
                    child: Column(
                      children: [
                        if (user.isMahasiswa) ...[
                          _buildMenuTile(
                            key: const Key('profile_edit_data_item'),
                            icon: Icons.edit_outlined,
                            title: 'Edit Data Diri',
                            subtitle: 'Perbarui nomor telepon dan program studi',
                            onTap: () => _showEditProfileSheet(user),
                          ),
                          const Divider(height: 1, indent: 66, color: AppTheme.border),
                        ],
                        _buildMenuTile(
                          key: const Key('profile_change_password_item'),
                          icon: Icons.lock_outline_rounded,
                          title: 'Ubah Password',
                          subtitle: 'Perbarui kata sandi untuk keamanan akun',
                          onTap: _showChangePasswordSheet,
                        ),
                        if (user.isMahasiswa) ...[
                          const Divider(height: 1, indent: 66, color: AppTheme.border),
                          _buildMenuTile(
                            key: const Key('profile_delete_account_item'),
                            icon: Icons.delete_forever_outlined,
                            title: 'Hapus Akun',
                            subtitle: 'Hapus permanen akun dan data profil mahasiswa',
                            onTap: () => _showDeleteAccountSheet(user),
                            isDestructive: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. Informasi & Layanan
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Informasi & Layanan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  Card(
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: AppTheme.border, width: 1.2),
                    ),
                    child: Column(
                      children: [
                        if (user.isMahasiswa) ...[
                          _buildMenuTile(
                            key: const Key('profile_guide_item'),
                            icon: Icons.menu_book_outlined,
                            title: 'Panduan Pelaporan',
                            subtitle: 'Lihat alur 4 tahap penanganan fasilitas kampus',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const StudentGuideScreen(),
                                ),
                              );
                            },
                          ),
                          const Divider(height: 1, indent: 66, color: AppTheme.border),
                        ],
                        _buildMenuTile(
                          key: const Key('profile_about_item'),
                          icon: Icons.info_outline_rounded,
                          title: 'Tentang Aplikasi',
                          subtitle: 'TechnoCare v1.0.0 • Sarana & Prasarana UM',
                          onTap: _showAboutDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 4. Tombol Logout
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.urgentRed,
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(color: AppTheme.urgentRed, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text(
                        'Keluar dari Akun (Logout)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: _confirmLogout,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  final FacilityRepository repository;
  final AppUser user;
  final VoidCallback onSaved;

  const _EditProfileSheet({
    required this.repository,
    required this.user,
    required this.onSaved,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _phoneController;
  late final List<String> _prodiOptions;
  late String _selectedProdi;
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: widget.user.phone ?? '');
    _prodiOptions = List<String>.from(campusProdiList);
    final currentProdi = (widget.user.prodi ?? '').trim();
    if (currentProdi.isNotEmpty && !_prodiOptions.contains(currentProdi)) {
      _prodiOptions.insert(0, currentProdi);
    }
    _selectedProdi = currentProdi.isNotEmpty ? currentProdi : _prodiOptions.first;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() {
      _isSaving = true;
      _inlineError = null;
    });
    final error = await widget.repository.updateOwnStudentProfile(
      phone: _phoneController.text.trim(),
      prodi: _selectedProdi,
    );
    if (!mounted) return;
    if (error == null) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      widget.onSaved();
    } else {
      setState(() {
        _isSaving = false;
        _inlineError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Edit Data Diri',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'NIM dan email kampus terkunci demi keabsahan laporan. Kamu dapat memperbarui nomor telepon dan program studi.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                if (_inlineError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _inlineError!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.urgentRed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  key: const Key('profile_edit_phone_field'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  maxLength: 20,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Nomor Telepon',
                    hintText: 'Contoh: 081234567890',
                    prefixIcon: Icon(Icons.phone_outlined, size: 20),
                    counterText: '',
                  ),
                  validator: (val) {
                    final digits = (val ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (digits.isEmpty) return 'Nomor telepon wajib diisi';
                    if (digits.length < 9) return 'Nomor telepon minimal 9 digit';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                const Text(
                  'Program Studi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                StyledDropdownFormField<String>(
                  value: _selectedProdi,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(
                      Icons.school_outlined,
                      size: 20,
                      color: AppTheme.primaryDark,
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  items: _prodiOptions
                      .map((p) => AppDropdownItem(value: p, label: p))
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (val) {
                          if (val != null) setState(() => _selectedProdi = val);
                        },
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isSaving
                            ? null
                            : () {
                                if (Navigator.canPop(context)) Navigator.pop(context);
                              },
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        key: const Key('profile_save_data_button'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryDark,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isSaving ? null : _submit,
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Simpan Perubahan',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  final FacilityRepository repository;
  final VoidCallback onSaved;

  const _ChangePasswordSheet({
    required this.repository,
    required this.onSaved,
  });

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _oldController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  String? _inlineError;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() {
      _isSaving = true;
      _inlineError = null;
    });
    widget.repository.clearDbError();
    final success = await widget.repository.changePassword(
      oldPassword: _oldController.text.trim(),
      newPassword: _newController.text.trim(),
    );
    if (!mounted) return;
    if (success) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      widget.onSaved();
    } else {
      setState(() {
        _isSaving = false;
        _inlineError = widget.repository.lastDbError ??
            'Password lama yang kamu masukkan salah. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ubah Password Akun',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Perbarui kata sandi secara berkala untuk menjaga keamanan akun kamu.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  if (_inlineError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _inlineError!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.urgentRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    key: const Key('profile_old_password_field'),
                    controller: _oldController,
                    obscureText: _obscureOld,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Password Saat Ini',
                      hintText: 'Masukkan password lama kamu',
                      suffixIcon: IconButton(
                        tooltip: _obscureOld ? 'Tampilkan password' : 'Sembunyikan password',
                        icon: Icon(_obscureOld ? Icons.visibility_off : Icons.visibility, size: 20),
                        onPressed: () => setState(() => _obscureOld = !_obscureOld),
                      ),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Password lama wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('profile_new_password_field'),
                    controller: _newController,
                    obscureText: _obscureNew,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Password Baru',
                      hintText: 'Minimal $minPasswordLength karakter',
                      suffixIcon: IconButton(
                        tooltip: _obscureNew ? 'Tampilkan password' : 'Sembunyikan password',
                        icon: Icon(_obscureNew ? Icons.visibility_off : Icons.visibility, size: 20),
                        onPressed: () => setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                    validator: (val) {
                      final text = val?.trim() ?? '';
                      if (text.isEmpty) return 'Password baru wajib diisi';
                      if (text.length < minPasswordLength) {
                        return 'Password minimal $minPasswordLength karakter';
                      }
                      if (text == _oldController.text.trim()) {
                        return 'Password baru harus berbeda dari password saat ini';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('profile_confirm_password_field'),
                    controller: _confirmController,
                    obscureText: _obscureConfirm,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Konfirmasi Password Baru',
                      hintText: 'Ulangi password baru',
                      suffixIcon: IconButton(
                        tooltip: _obscureConfirm ? 'Tampilkan password' : 'Sembunyikan password',
                        icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility, size: 20),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                    validator: (val) {
                      final text = val?.trim() ?? '';
                      if (text.isEmpty) return 'Konfirmasi password wajib diisi';
                      if (text != _newController.text.trim()) {
                        return 'Password konfirmasi tidak cocok';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isSaving
                              ? null
                              : () {
                                  if (Navigator.canPop(context)) Navigator.pop(context);
                                },
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          key: const Key('profile_save_password_button'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryDark,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isSaving ? null : _submit,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Simpan Password Baru',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeleteAccountSheet extends StatefulWidget {
  final FacilityRepository repository;
  final AppUser user;
  final VoidCallback onDeleted;

  const _DeleteAccountSheet({
    required this.repository,
    required this.user,
    required this.onDeleted,
  });

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isDeleting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });
    final error = await widget.repository.deleteOwnStudentAccount(
      _passwordController.text.trim(),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isDeleting = false;
        _errorMessage = error;
      });
      return;
    }
    if (Navigator.canPop(context)) Navigator.pop(context);
    widget.onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.urgentRed,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Hapus Akun Permanen',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: const Text(
                    'Tindakan ini tidak dapat dibatalkan. Akun login, nama, NIM, email kampus, nomor HP, dan notifikasi pribadi kamu akan dihapus permanen. Riwayat laporan fasilitas yang pernah dikirim akan dianonimkan untuk arsip perbaikan kampus.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF991B1B),
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('delete_account_password_field'),
                  controller: _passwordController,
                  enabled: !_isDeleting,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi Password Saat Ini',
                    hintText: 'Masukkan password akun kamu',
                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword ? 'Tampilkan password' : 'Sembunyikan password',
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Password saat ini wajib diisi'
                      : null,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.urgentRed,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isDeleting
                            ? null
                            : () {
                                if (Navigator.canPop(context)) Navigator.pop(context);
                              },
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        key: const Key('delete_account_confirm_button'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.urgentRed,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isDeleting ? null : _submit,
                        child: _isDeleting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Hapus Akun Saya',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
