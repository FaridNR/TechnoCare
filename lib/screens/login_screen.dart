import 'package:flutter/material.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  final FacilityRepository repository;

  const LoginScreen({super.key, required this.repository});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController(text: '2411001');
  final _passwordController = TextEditingController(text: '2411001');
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _isAdminMode = false;

  void _handleLogin() {
    if (_formKey.currentState!.validate()) {
      final username = _usernameController.text.trim();
      final password = _passwordController.text.trim();

      final success = widget.repository.login(username, password);
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.urgentRed,
            content: Text(
              _isAdminMode
                  ? 'Login Admin gagal. Periksa username dan password.'
                  : 'NIM atau password salah. Password awal default adalah NIM kamu.',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _fillAccount(String user, String pass, bool isAdmin) {
    setState(() {
      _isAdminMode = isAdmin;
      _usernameController.text = user;
      _passwordController.text = pass;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Logo Universitas Mulia
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.15),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/logo_mulia.png',
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => const Icon(
                          Icons.apartment,
                          size: 54,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'CampusCare',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Monitoring Fasilitas Universitas Mulia',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Toggle Peran: Mahasiswa / Admin
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _isAdminMode = false;
                                _usernameController.text = '2411001';
                                _passwordController.text = '2411001';
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !_isAdminMode ? AppTheme.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Mahasiswa',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: !_isAdminMode ? Colors.white : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _isAdminMode = true;
                                _usernameController.text = 'admin';
                                _passwordController.text = 'admin';
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _isAdminMode ? AppTheme.secondary : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Admin Sarpras',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _isAdminMode ? Colors.white : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Input Username / NIM
                  TextFormField(
                    controller: _usernameController,
                    keyboardType: _isAdminMode ? TextInputType.text : TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _isAdminMode ? 'Username Admin' : 'NIM Mahasiswa',
                      hintText: _isAdminMode ? 'admin' : 'Contoh: 2411001',
                      prefixIcon: const Icon(Icons.person_outline, size: 20),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Username / NIM wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),

                  // Input Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: _isAdminMode ? 'Password Admin' : 'Password (Default: NIM)',
                      hintText: 'Masukkan password kamu',
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Password wajib diisi' : null,
                  ),
                  const SizedBox(height: 8),

                  // Info Default Login
                  Row(
                    children: [
                      Icon(Icons.info_outline, size: 14, color: AppTheme.textSecondary.withValues(alpha: 0.8)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _isAdminMode
                              ? 'Admin: Username "admin", Password "admin".'
                              : 'Mahasiswa: Gunakan NIM sebagai username & password default.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Tombol Masuk
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isAdminMode ? AppTheme.secondary : AppTheme.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _handleLogin,
                    child: Text(
                      _isAdminMode ? 'Masuk Sebagai Admin Sarpras' : 'Masuk Sebagai Mahasiswa',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Pilihan Akun Cepat (Quick Demo Chips)
                  const Text(
                    'Pilih Akun Demo Cepat:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.school, size: 14, color: AppTheme.primary),
                        label: const Text('Farid (2411001)', style: TextStyle(fontSize: 11)),
                        onPressed: () => _fillAccount('2411001', '2411001', false),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.school, size: 14, color: AppTheme.primary),
                        label: const Text('Reva (2411003)', style: TextStyle(fontSize: 11)),
                        onPressed: () => _fillAccount('2411003', '2411003', false),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.admin_panel_settings, size: 14, color: AppTheme.secondary),
                        label: const Text('Admin Sarpras', style: TextStyle(fontSize: 11)),
                        onPressed: () => _fillAccount('admin', 'admin', true),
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
