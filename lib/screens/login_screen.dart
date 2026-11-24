import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';

class LoginScreen extends StatefulWidget {
  final FacilityRepository repository;

  const LoginScreen({super.key, required this.repository});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _rememberLogin = false;

  @override
  void initState() {
    super.initState();
    _rememberLogin = widget.repository.isRememberLogin;
    _usernameController = TextEditingController(
      text: widget.repository.savedUsername ?? '',
    );
    _passwordController = TextEditingController(
      text: widget.repository.savedPassword ?? '',
    );
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isRemembered = prefs.getBool('cc_remember_login') ?? false;
      if (isRemembered && mounted) {
        setState(() {
          _rememberLogin = true;
          _usernameController.text = prefs.getString('cc_saved_username') ?? '';
          _passwordController.text = prefs.getString('cc_saved_password') ?? '';
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      final username = _usernameController.text.trim();
      final password = _passwordController.text.trim();

      final status = await widget.repository.loginDetailed(
        username,
        password,
        rememberLogin: _rememberLogin,
      );

      if (status != LoginStatus.success && mounted) {
        final message = status == LoginStatus.nimSalah
            ? 'NIM salah. Akun atau NIM tidak terdaftar.'
            : 'Password salah. Periksa kembali password kamu.';

        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.urgentRed,
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _fillAccount(String user, String pass) {
    setState(() {
      _usernameController.text = user;
      _passwordController.text = pass;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CampusBackground(
        child: SafeArea(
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
                    width: 96,
                    height: 96,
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
                    'TechnoCare',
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
                  const SizedBox(height: 28),

                  // Form Input Tunggal NIM
                  TextFormField(
                    controller: _usernameController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'NIM',
                      floatingLabelBehavior: FloatingLabelBehavior.never,
                      hintText: 'Masukkan NIM akun kamu',
                      prefixIcon: Icon(Icons.badge_outlined, size: 20),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'NIM wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      floatingLabelBehavior: FloatingLabelBehavior.never,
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
                  const SizedBox(height: 10),

                  // Info Akun
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 14, color: AppTheme.textSecondary.withValues(alpha: 0.8)),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Mahasiswa login menggunakan NIM (password awal: NIM). Admin login menggunakan akun sarpras.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Checkbox Ingat Login
                  InkWell(
                    onTap: () => setState(() => _rememberLogin = !_rememberLogin),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            height: 24,
                            width: 24,
                            child: Checkbox(
                              value: _rememberLogin,
                              activeColor: AppTheme.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              onChanged: (val) => setState(() => _rememberLogin = val ?? false),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Ingat Login',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Tombol Login
                  SizedBox(
                    height: 50,
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryDark,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 2,
                        shadowColor: AppTheme.primary.withValues(alpha: 0.35),
                      ),
                      onPressed: _handleLogin,
                      child: const Text(
                        'Login',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Quick Demo Chips
                  const Text(
                    'Pilih Akun Uji Coba Cepat:',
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
                        onPressed: () => _fillAccount('2411001', '2411001'),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.school, size: 14, color: AppTheme.primary),
                        label: const Text('Reva (2411003)', style: TextStyle(fontSize: 11)),
                        onPressed: () => _fillAccount('2411003', '2411003'),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.admin_panel_settings, size: 14, color: AppTheme.secondary),
                        label: const Text('Admin Sarpras', style: TextStyle(fontSize: 11)),
                        onPressed: () => _fillAccount('admin', 'admin'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
}
