import 'package:flutter/material.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';

class ProfileScreen extends StatefulWidget {
  final FacilityRepository repository;

  const ProfileScreen({super.key, required this.repository});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFormKey = GlobalKey<FormState>();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword() async {
    if (_passwordFormKey.currentState!.validate()) {
      final oldPass = _oldPasswordController.text.trim();
      final newPass = _newPasswordController.text.trim();

      widget.repository.clearDbError();
      final success = await widget.repository.changePassword(
        oldPassword: oldPass,
        newPassword: newPass,
      );
      if (!mounted) return;

      if (success) {
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.primary,
            content: Text('Password berhasil diperbarui! Gunakan password baru saat login berikutnya.'),
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.urgentRed,
            content: Text(
              widget.repository.lastDbError ??
                  'Password lama yang kamu masukkan salah. Silakan coba lagi.',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final user = widget.repository.currentUser;
        if (user == null) {
          return const Center(child: Text('Belum login.'));
        }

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
                        : (user.isTeknisi ? Icons.engineering_rounded : Icons.admin_panel_settings_rounded),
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
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      Text(
                        user.isMahasiswa
                            ? 'Akun Mahasiswa UM'
                            : (user.isTeknisi ? 'Tim Teknisi Sarpras UM' : 'Pengelola Sarpras UM'),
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
                // Card Identitas Profil
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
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
                                  : (user.isTeknisi ? Icons.engineering_rounded : Icons.admin_panel_settings_rounded),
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
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: user.isMahasiswa ? AppTheme.primaryContainer : AppTheme.primaryDark,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  user.isMahasiswa
                                      ? 'Mahasiswa Aktif'
                                      : (user.isTeknisi ? 'Teknisi Sarpras UM' : 'Admin Sarpras UM'),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: user.isMahasiswa ? AppTheme.primaryDark : Colors.white,
                                  ),
                                ),
                              ),
                              if (user.isMahasiswa) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'NIM: ${user.nim ?? "-"}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  user.prodi ?? "S1 Informatika",
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                ),
                              ] else if (user.isTeknisi) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'ID Teknisi: ${user.username}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                                ),
                              ] else ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Username: ${user.username}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Card Ubah Password
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppTheme.border, width: 1.2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _passwordFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.lock_outline, color: AppTheme.primary, size: 20),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Ubah Password Akun',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Perbarui password secara berkala untuk menjaga keamanan akun kamu.',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                          const Divider(height: 20, color: AppTheme.border),

                          // Password Lama
                          TextFormField(
                            controller: _oldPasswordController,
                            obscureText: _obscureOld,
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

                          // Password Baru
                          TextFormField(
                            controller: _newPasswordController,
                            obscureText: _obscureNew,
                            decoration: InputDecoration(
                              labelText: 'Password Baru',
                              hintText: 'Minimal 6 karakter',
                              suffixIcon: IconButton(
                                tooltip: _obscureNew ? 'Tampilkan password' : 'Sembunyikan password',
                                icon: Icon(_obscureNew ? Icons.visibility_off : Icons.visibility, size: 20),
                                onPressed: () => setState(() => _obscureNew = !_obscureNew),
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

                          // Konfirmasi Password Baru
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirm,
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
                              if (val == null || val.trim().isEmpty) {
                                return 'Konfirmasi password wajib diisi';
                              }
                              if (val.trim() != _newPasswordController.text.trim()) {
                                return 'Password konfirmasi tidak cocok';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),

                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryDark,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 2,
                                shadowColor: AppTheme.primary.withValues(alpha: 0.35),
                              ),
                              icon: const Icon(Icons.save_outlined, size: 18),
                              label: const Text('Simpan Password Baru'),
                              onPressed: _handleChangePassword,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Tombol Logout Merah
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.urgentRed,
                      side: const BorderSide(color: AppTheme.urgentRed, width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Keluar dari Akun (Logout)', style: TextStyle(fontWeight: FontWeight.bold)),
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
