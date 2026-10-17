import 'package:flutter/material.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';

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

  void _handleChangePassword() {
    if (_passwordFormKey.currentState!.validate()) {
      final oldPass = _oldPasswordController.text.trim();
      final newPass = _newPasswordController.text.trim();

      final success = widget.repository.changePassword(
        oldPassword: oldPass,
        newPassword: newPass,
      );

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
          const SnackBar(
            backgroundColor: AppTheme.urgentRed,
            content: Text('Password lama yang kamu masukkan salah. Silakan coba lagi.'),
            duration: Duration(seconds: 3),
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
          appBar: AppBar(
            title: const Text('Profil Pengguna'),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout, color: AppTheme.urgentRed),
                tooltip: 'Logout',
                onPressed: _confirmLogout,
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Card Identitas Profil
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: user.isMahasiswa
                                ? AppTheme.primaryContainer
                                : AppTheme.secondary.withValues(alpha: 0.15),
                            border: Border.all(
                              color: user.isMahasiswa
                                  ? AppTheme.primary.withValues(alpha: 0.3)
                                  : AppTheme.secondary.withValues(alpha: 0.3),
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              user.isMahasiswa ? Icons.person : Icons.admin_panel_settings,
                              size: 36,
                              color: user.isMahasiswa ? AppTheme.primary : AppTheme.secondary,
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
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: user.isMahasiswa ? AppTheme.primaryContainer : AppTheme.secondary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  user.isMahasiswa ? 'Mahasiswa Aktif' : 'Administrator Sarpras',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: user.isMahasiswa ? AppTheme.primary : AppTheme.secondary,
                                  ),
                                ),
                              ),
                              if (user.isMahasiswa) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'NIM: ${user.nim ?? "-"}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                ),
                                Text(
                                  '${user.prodi ?? "-"} • Kelas ${user.kelas ?? "-"}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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

                // Card Ubah Password
                Card(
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
                            'Perbarui kata sandi secara berkala untuk menjaga keamanan akun kamu.',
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
                              hintText: 'Minimal 4 karakter',
                              suffixIcon: IconButton(
                                icon: Icon(_obscureNew ? Icons.visibility_off : Icons.visibility, size: 20),
                                onPressed: () => setState(() => _obscureNew = !_obscureNew),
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

                          // Konfirmasi Password Baru
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirm,
                            decoration: InputDecoration(
                              labelText: 'Konfirmasi Password Baru',
                              hintText: 'Ulangi password baru',
                              suffixIcon: IconButton(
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

                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: const Text('Simpan Password Baru'),
                            onPressed: _handleChangePassword,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Tombol Logout Merah
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.urgentRed,
                    side: const BorderSide(color: AppTheme.urgentRed),
                  ),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Keluar dari Akun (Logout)'),
                  onPressed: _confirmLogout,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}
