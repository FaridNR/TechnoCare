import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/facility_database.dart';
import '../models/facility_models.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_background.dart';

enum _AuthViewMode {
  login,
  signUp,
  verifyOtp,
  completeProfile,
  forgotPassword,
}

class LoginScreen extends StatefulWidget {
  final FacilityRepository repository;

  const LoginScreen({super.key, required this.repository});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Login controllers
  late final TextEditingController _identifierController;
  late final TextEditingController _passwordController;
  final _loginFormKey = GlobalKey<FormState>();

  // Sign Up controllers
  final _nameController = TextEditingController();
  final _nimController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _signUpPasswordController = TextEditingController();
  final _signUpConfirmPasswordController = TextEditingController();
  final _signUpFormKey = GlobalKey<FormState>();
  final _completeProfileFormKey = GlobalKey<FormState>();
  String _selectedProdi = campusProdiList.first;

  // OTP controllers
  final _otpEmailController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFormKey = GlobalKey<FormState>();
  String _pendingOtpEmail = '';
  int _resendCooldown = 0;
  Timer? _resendTimer;

  // Forgot password controllers
  final _forgotEmailController = TextEditingController();
  final _forgotOtpController = TextEditingController();
  final _forgotFormKey = GlobalKey<FormState>();
  bool _resetLinkSent = false;

  _AuthViewMode _mode = _AuthViewMode.login;
  bool _obscurePassword = true;
  bool _obscureSignUpPassword = true;
  bool _obscureSignUpConfirm = true;
  bool _rememberLogin = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _rememberLogin = widget.repository.isRememberLogin;
    _identifierController = TextEditingController(
      text: widget.repository.savedUsername ?? '',
    );
    _passwordController = TextEditingController();
    if (widget.repository.isSignupProfilePending) {
      _mode = _AuthViewMode.completeProfile;
      _pendingOtpEmail = widget.repository.pendingSignupEmail ?? '';
    }
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isRemembered = prefs.getBool('cc_remember_login') ?? false;
      if (isRemembered && mounted) {
        setState(() {
          _rememberLogin = true;
          if (_identifierController.text.isEmpty) {
            _identifierController.text = prefs.getString('cc_saved_username') ?? '';
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _identifierController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _nimController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmPasswordController.dispose();
    _otpEmailController.dispose();
    _otpController.dispose();
    _forgotEmailController.dispose();
    _forgotOtpController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown -= 1);
      }
    });
  }

  void _showSnackBar(String message, {bool isError = true, SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppTheme.urgentRed : AppTheme.primaryDark,
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
        action: action,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (!_loginFormKey.currentState!.validate() || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();

    final status = await widget.repository.loginDetailed(
      identifier,
      password,
      rememberLogin: _rememberLogin,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (status == LoginStatus.success) return;

    if (status == LoginStatus.emailNotConfirmed) {
      final candidateEmail = isCampusStudentEmail(identifier) ? identifier.toLowerCase() : '';
      _showSnackBar(
        widget.repository.lastAuthError ??
            'Akun belum diverifikasi. Masukkan kode OTP yang dikirim ke email kampusmu.',
        action: SnackBarAction(
          label: 'Masukkan OTP',
          textColor: Colors.white,
          onPressed: () {
            if (!mounted) return;
            setState(() {
              _pendingOtpEmail = candidateEmail;
              _otpEmailController.text = candidateEmail;
              _otpController.clear();
              _mode = _AuthViewMode.verifyOtp;
            });
          },
        ),
      );
      return;
    }

    final message = switch (status) {
      LoginStatus.lockedOut =>
        widget.repository.lastAuthError ??
            'Terlalu banyak percobaan gagal. Coba lagi dalam ${widget.repository.remainingLockoutSeconds} detik.',
      LoginStatus.invalidDomain =>
        widget.repository.lastAuthError ??
            'Login dengan email hanya diizinkan menggunakan @$studentEmailDomain.',
      LoginStatus.connectionError =>
        'Server TechnoCare tidak bisa dihubungi. Periksa koneksi internet lalu coba lagi.',
      _ => 'Email/NIM atau password salah. Periksa kembali data login kamu.',
    };
    _showSnackBar(message);
  }

  Future<void> _handleSignUp() async {
    if (!_signUpFormKey.currentState!.validate() || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final email = _emailController.text.trim().toLowerCase();
    final error = await widget.repository.requestStudentSignupOtp(email);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      _showSnackBar(error);
      return;
    }

    setState(() {
      _pendingOtpEmail = email;
      _otpEmailController.text = email;
      _otpController.clear();
      _mode = _AuthViewMode.verifyOtp;
    });
    _startResendCooldown();
    _showSnackBar(
      'Kode OTP telah dikirim ke $email. Cek Inbox atau folder Spam.',
      isError: false,
    );
  }

  String get _effectiveOtpEmail =>
      _pendingOtpEmail.isNotEmpty ? _pendingOtpEmail : _otpEmailController.text.trim().toLowerCase();

  Future<void> _handleVerifyOtp() async {
    if (!_otpFormKey.currentState!.validate() || _isSubmitting) return;
    final targetEmail = _effectiveOtpEmail;
    if (!isCampusStudentEmail(targetEmail)) {
      _showSnackBar('Masukkan email resmi @$studentEmailDomain yang didaftarkan.');
      return;
    }
    setState(() => _isSubmitting = true);

    final error = await widget.repository.verifyStudentSignupEmailOtp(
      email: targetEmail,
      token: _otpController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      _showSnackBar(error);
      return;
    }

    if (widget.repository.isLoggedIn) {
      _showSnackBar('Verifikasi berhasil! Selamat datang di TechnoCare.', isError: false);
      return;
    }

    setState(() {
      _pendingOtpEmail = targetEmail;
      _mode = _AuthViewMode.completeProfile;
    });
    _showSnackBar(
      'Email terverifikasi! Lengkapi data diri dan buat password akunmu.',
      isError: false,
    );
  }

  Future<void> _handleCompleteProfile() async {
    if (!_completeProfileFormKey.currentState!.validate() || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final error = await widget.repository.completeStudentSignupProfile(
      name: _nameController.text.trim(),
      nim: _nimController.text.trim(),
      prodi: _selectedProdi,
      phone: _phoneController.text.trim(),
      password: _signUpPasswordController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      _showSnackBar(error);
      return;
    }

    _showSnackBar('Pendaftaran selesai! Selamat datang di TechnoCare.', isError: false);
  }

  void _handleCancelCompleteProfile() {
    widget.repository.cancelStudentSignupProfile();
    setState(() {
      _pendingOtpEmail = '';
      _otpController.clear();
      _signUpPasswordController.clear();
      _signUpConfirmPasswordController.clear();
      _mode = _AuthViewMode.login;
    });
  }

  Future<void> _handleResendOtp() async {
    final targetEmail = _effectiveOtpEmail;
    if (_resendCooldown > 0 || _isSubmitting) return;
    if (!isCampusStudentEmail(targetEmail)) {
      _showSnackBar('Isi email @$studentEmailDomain terlebih dahulu untuk kirim ulang OTP.');
      return;
    }
    setState(() => _isSubmitting = true);

    final error = await widget.repository.resendStudentSignupOtp(targetEmail);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      _showSnackBar(error);
      return;
    }

    _startResendCooldown();
    _showSnackBar('Kode OTP baru telah dikirim ke $targetEmail.', isError: false);
  }

  Future<void> _handleForgotPassword() async {
    if (!_forgotFormKey.currentState!.validate() || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final email = _forgotEmailController.text.trim().toLowerCase();
    final error = await widget.repository.requestPasswordReset(email);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      _showSnackBar(error);
      return;
    }

    setState(() {
      _resetLinkSent = true;
      _forgotOtpController.clear();
    });
    _showSnackBar(
      'Link reset password telah dikirim ke $email. Kamu juga bisa memasukkan kode OTP dari email.',
      isError: false,
    );
  }

  Future<void> _handleVerifyRecoveryOtp() async {
    if (_isSubmitting) return;
    final email = _forgotEmailController.text.trim().toLowerCase();
    final token = _forgotOtpController.text.trim();
    if (!isCampusStudentEmail(email)) {
      _showSnackBar('Masukkan email @$studentEmailDomain yang terdaftar.');
      return;
    }
    if (token.length < 6) {
      _showSnackBar('Masukkan kode OTP 6 digit dari email kampusmu.');
      return;
    }
    setState(() => _isSubmitting = true);

    final error = await widget.repository.verifyPasswordRecoveryOtp(
      email: email,
      token: token,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      _showSnackBar(error);
    }
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.14),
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
                size: 50,
                color: AppTheme.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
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
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildModeSwitcher() {
    final isLoginTab = _mode == _AuthViewMode.login;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('auth_tab_login'),
                onTap: _isSubmitting ? null : () => setState(() => _mode = _AuthViewMode.login),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isLoginTab ? AppTheme.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: isLoginTab
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isLoginTab ? FontWeight.w800 : FontWeight.w600,
                      color: isLoginTab ? AppTheme.primaryDark : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('auth_tab_signup'),
                onTap: _isSubmitting ? null : () => setState(() => _mode = _AuthViewMode.signUp),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: !isLoginTab ? AppTheme.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: !isLoginTab
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    'Sign Up',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: !isLoginTab ? FontWeight.w800 : FontWeight.w600,
                      color: !isLoginTab ? AppTheme.primaryDark : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('login_identifier_field'),
            controller: _identifierController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email atau NIM',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'Email kampus atau NIM kamu',
              prefixIcon: Icon(Icons.badge_outlined, size: 20),
            ),
            validator: (val) {
              final text = val?.trim() ?? '';
              if (text.isEmpty) return 'Email atau NIM wajib diisi';
              if (text.contains('@') && !isCampusStudentEmail(text)) {
                return 'Gunakan email @$studentEmailDomain';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('login_password_field'),
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleLogin(),
            decoration: InputDecoration(
              labelText: 'Password',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'Masukkan password kamu',
              prefixIcon: const Icon(Icons.lock_outline, size: 20),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Tampilkan password' : 'Sembunyikan password',
                icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (val) =>
                (val == null || val.trim().isEmpty) ? 'Password wajib diisi' : null,
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              InkWell(
                onTap: () => setState(() => _rememberLogin = !_rememberLogin),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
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
              TextButton(
                key: const Key('forgot_password_button'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primaryDark,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: _isSubmitting
                    ? null
                    : () {
                        final typed = _identifierController.text.trim();
                        if (typed.contains('@')) {
                          _forgotEmailController.text = typed;
                        }
                        setState(() {
                          _resetLinkSent = false;
                          _mode = _AuthViewMode.forgotPassword;
                        });
                      },
                child: const Text(
                  'Lupa Password?',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('login_submit_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 2,
                shadowColor: AppTheme.primary.withValues(alpha: 0.35),
              ),
              onPressed: _isSubmitting ? null : _handleLogin,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text(
                      'Login',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 14,
                color: AppTheme.textSecondary.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Mahasiswa login memakai email @$studentEmailDomain atau NIM.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSignUpStepper(int activeStep) {
    const labels = ['Email', 'OTP', 'Data Diri'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 24,
                height: 2,
                color: i < activeStep ? AppTheme.primary : AppTheme.border,
              ),
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (i + 1) < activeStep
                        ? AppTheme.primary
                        : ((i + 1) == activeStep ? AppTheme.primaryDark : AppTheme.surfaceMuted),
                    border: Border.all(
                      color: (i + 1) <= activeStep ? AppTheme.primaryDark : AppTheme.border,
                    ),
                  ),
                  child: (i + 1) < activeStep
                      ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: (i + 1) == activeStep ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: (i + 1) == activeStep ? FontWeight.w700 : FontWeight.w500,
                    color: (i + 1) <= activeStep ? AppTheme.textPrimary : AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSignUpForm() {
    return Form(
      key: _signUpFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSignUpStepper(1),
          const SizedBox(height: 16),
          const Text(
            'Verifikasi Email Kampus',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Daftarkan email resmi kampusmu terlebih dahulu. Setelah kode OTP diverifikasi, kamu akan mengisi data diri dan membuat password.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('signup_email_field'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleSignUp(),
            decoration: const InputDecoration(
              labelText: 'Email Kampus',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'nama@$studentEmailDomain',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
            validator: (val) {
              final text = val?.trim() ?? '';
              if (text.isEmpty) return 'Email kampus wajib diisi';
              if (!isCampusStudentEmail(text)) {
                return 'Wajib menggunakan email @$studentEmailDomain';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('signup_submit_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 2,
                shadowColor: AppTheme.primary.withValues(alpha: 0.35),
              ),
              onPressed: _isSubmitting ? null : _handleSignUp,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text(
                      'Kirim Kode OTP',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Kode OTP 6 digit akan dikirim ke email @$studentEmailDomain yang kamu masukkan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _buildCompleteProfileForm() {
    final verifiedEmail = _pendingOtpEmail.isNotEmpty
        ? _pendingOtpEmail
        : (widget.repository.pendingSignupEmail ?? '');
    return Form(
      key: _completeProfileFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSignUpStepper(3),
          const SizedBox(height: 16),
          const Text(
            'Lengkapi Data Diri',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Email kampusmu sudah terverifikasi. Isi data mahasiswa dan buat password untuk masuk ke TechnoCare.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            key: const Key('verified_email_badge'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.mintAccent),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_outlined, color: AppTheme.primaryDark, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verifiedEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                      const Text(
                        'Email kampus terverifikasi',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('signup_name_field'),
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'Masukkan nama lengkap sesuai KTM',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
              counterText: '',
            ),
            validator: (val) =>
                (val == null || val.trim().isEmpty) ? 'Nama lengkap wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('signup_nim_field'),
            controller: _nimController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            maxLength: 20,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'NIM',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'Masukkan NIM mahasiswa',
              prefixIcon: Icon(Icons.badge_outlined, size: 20),
              counterText: '',
            ),
            validator: (val) {
              final text = val?.trim() ?? '';
              if (text.isEmpty) return 'NIM wajib diisi';
              if (text.length < 4) return 'NIM minimal 4 digit';
              return null;
            },
          ),
          const SizedBox(height: 12),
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
              prefixIcon: Icon(Icons.school_outlined, size: 20, color: AppTheme.primaryDark),
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            items: campusProdiList
                .map((p) => AppDropdownItem(value: p, label: p))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedProdi = val);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('signup_phone_field'),
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            maxLength: 20,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]'))],
            decoration: const InputDecoration(
              labelText: 'Nomor Telepon',
              floatingLabelBehavior: FloatingLabelBehavior.never,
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
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('signup_password_field'),
            controller: _signUpPasswordController,
            obscureText: _obscureSignUpPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'Minimal $minPasswordLength karakter',
              prefixIcon: const Icon(Icons.lock_outline, size: 20),
              suffixIcon: IconButton(
                tooltip: _obscureSignUpPassword ? 'Tampilkan password' : 'Sembunyikan password',
                icon: Icon(_obscureSignUpPassword ? Icons.visibility_off : Icons.visibility, size: 20),
                onPressed: () => setState(() => _obscureSignUpPassword = !_obscureSignUpPassword),
              ),
            ),
            validator: (val) {
              final text = val?.trim() ?? '';
              if (text.isEmpty) return 'Password wajib diisi';
              if (text.length < minPasswordLength) {
                return 'Password minimal $minPasswordLength karakter';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('signup_confirm_password_field'),
            controller: _signUpConfirmPasswordController,
            obscureText: _obscureSignUpConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleCompleteProfile(),
            decoration: InputDecoration(
              labelText: 'Konfirmasi Password',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'Ulangi password',
              prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: _obscureSignUpConfirm ? 'Tampilkan password' : 'Sembunyikan password',
                icon: Icon(_obscureSignUpConfirm ? Icons.visibility_off : Icons.visibility, size: 20),
                onPressed: () => setState(() => _obscureSignUpConfirm = !_obscureSignUpConfirm),
              ),
            ),
            validator: (val) {
              final text = val?.trim() ?? '';
              if (text.isEmpty) return 'Konfirmasi password wajib diisi';
              if (text != _signUpPasswordController.text.trim()) {
                return 'Konfirmasi password tidak cocok';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('complete_profile_submit_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 2,
                shadowColor: AppTheme.primary.withValues(alpha: 0.35),
              ),
              onPressed: _isSubmitting ? null : _handleCompleteProfile,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text(
                      'Selesaikan Pendaftaran',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('complete_profile_cancel_button'),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textSecondary,
              minimumSize: const Size.fromHeight(44),
            ),
            onPressed: _isSubmitting ? null : _handleCancelCompleteProfile,
            child: const Text('Batal & Kembali ke Login'),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyOtpForm() {
    return Form(
      key: _otpFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSignUpStepper(2),
          const SizedBox(height: 16),
          const Text(
            'Verifikasi Email Kampus',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _pendingOtpEmail.isNotEmpty
                ? 'Masukkan kode OTP 6 digit yang dikirim ke $_pendingOtpEmail'
                : 'Masukkan email kampus yang kamu daftarkan beserta kode OTP 6 digit dari inbox.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          if (_pendingOtpEmail.isEmpty) ...[
            TextFormField(
              key: const Key('otp_email_field'),
              controller: _otpEmailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email Kampus',
                floatingLabelBehavior: FloatingLabelBehavior.never,
                hintText: 'nama@$studentEmailDomain',
                prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
              ),
              validator: (val) {
                final text = val?.trim() ?? '';
                if (text.isEmpty) return 'Email kampus wajib diisi';
                if (!isCampusStudentEmail(text)) {
                  return 'Wajib menggunakan email @$studentEmailDomain';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(
            key: const Key('otp_code_field'),
            controller: _otpController,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
              color: AppTheme.textPrimary,
            ),
            decoration: const InputDecoration(
              labelText: 'Kode OTP',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: '000000',
              counterText: '',
            ),
            validator: (val) {
              final text = val?.trim() ?? '';
              if (text.length < 6) return 'Masukkan 6 digit kode OTP dari email';
              return null;
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('otp_verify_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isSubmitting ? null : _handleVerifyOtp,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text(
                      'Verifikasi OTP',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            key: const Key('otp_resend_button'),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.primaryDark,
              minimumSize: const Size.fromHeight(44),
            ),
            onPressed: (_resendCooldown > 0 || _isSubmitting) ? null : _handleResendOtp,
            child: Text(
              _resendCooldown > 0
                  ? 'Kirim ulang OTP ($_resendCooldown dtk)'
                  : 'Kirim Ulang Kode OTP',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textSecondary,
              minimumSize: const Size.fromHeight(44),
            ),
            onPressed: _isSubmitting
                ? null
                : () => setState(() => _mode = _AuthViewMode.login),
            child: const Text('Kembali ke Login'),
          ),
        ],
      ),
    );
  }

  Widget _buildForgotPasswordForm() {
    return Form(
      key: _forgotFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Lupa Password',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Masukkan email kampus yang terdaftar. Tautan untuk mengganti password akan dikirim ke email kamu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          if (_resetLinkSent) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.mintAccent),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.mark_email_read_outlined, color: AppTheme.primaryDark, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Instruksi reset password telah dikirim ke ${_forgotEmailController.text.trim().toLowerCase()}. Masukkan kode OTP 6 digit dari email di bawah ini, atau buka tautan reset dari Inbox/Spam.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.primaryDark,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('forgot_otp_field'),
              controller: _forgotOtpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Kode OTP Reset (6 digit)',
                floatingLabelBehavior: FloatingLabelBehavior.never,
                hintText: 'Masukkan kode OTP dari email',
                prefixIcon: Icon(Icons.pin_outlined, size: 20),
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: OutlinedButton(
                key: const Key('forgot_verify_otp_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryDark,
                  side: const BorderSide(color: AppTheme.primaryDark, width: 1.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isSubmitting ? null : _handleVerifyRecoveryOtp,
                child: const Text(
                  'Verifikasi Kode OTP Reset',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            key: const Key('forgot_email_field'),
            controller: _forgotEmailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleForgotPassword(),
            decoration: const InputDecoration(
              labelText: 'Email Kampus',
              floatingLabelBehavior: FloatingLabelBehavior.never,
              hintText: 'nama@$studentEmailDomain',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
            validator: (val) {
              final text = val?.trim() ?? '';
              if (text.isEmpty) return 'Email kampus wajib diisi';
              if (!isCampusStudentEmail(text)) {
                return 'Masukkan email @$studentEmailDomain';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('forgot_submit_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isSubmitting ? null : _handleForgotPassword,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      _resetLinkSent ? 'Kirim Ulang Link Reset' : 'Kirim Link Reset Password',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textSecondary,
              minimumSize: const Size.fromHeight(44),
            ),
            onPressed: _isSubmitting
                ? null
                : () => setState(() => _mode = _AuthViewMode.login),
            child: const Text('Kembali ke Login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showSwitcher = _mode == _AuthViewMode.login || _mode == _AuthViewMode.signUp;
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CampusBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 22),
                    if (showSwitcher) ...[
                      _buildModeSwitcher(),
                      const SizedBox(height: 18),
                    ],
                    switch (_mode) {
                      _AuthViewMode.login => _buildLoginForm(),
                      _AuthViewMode.signUp => _buildSignUpForm(),
                      _AuthViewMode.verifyOtp => _buildVerifyOtpForm(),
                      _AuthViewMode.completeProfile => _buildCompleteProfileForm(),
                      _AuthViewMode.forgotPassword => _buildForgotPasswordForm(),
                    },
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

/// Layar pengaturan password baru setelah pengguna membuka tautan reset dari email.
class ResetPasswordScreen extends StatefulWidget {
  final FacilityRepository repository;

  const ResetPasswordScreen({super.key, required this.repository});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);

    final error = await widget.repository.completePasswordRecovery(
      _newPassController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error == null ? AppTheme.primaryDark : AppTheme.urgentRed,
        content: Text(
          error ?? 'Password baru berhasil disimpan! Silakan login dengan password baru.',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CampusBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.lock_reset_rounded, size: 52, color: AppTheme.primaryDark),
                      const SizedBox(height: 12),
                      const Text(
                        'Buat Password Baru',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Masukkan password baru untuk akun TechnoCare kamu.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        key: const Key('recovery_new_password_field'),
                        controller: _newPassController,
                        obscureText: _obscureNew,
                        decoration: InputDecoration(
                          labelText: 'Password Baru',
                          floatingLabelBehavior: FloatingLabelBehavior.never,
                          hintText: 'Minimal $minPasswordLength karakter',
                          prefixIcon: const Icon(Icons.lock_outline, size: 20),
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
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('recovery_confirm_password_field'),
                        controller: _confirmPassController,
                        obscureText: _obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi Password Baru',
                          floatingLabelBehavior: FloatingLabelBehavior.never,
                          hintText: 'Ulangi password baru',
                          prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirm ? 'Tampilkan password' : 'Sembunyikan password',
                            icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility, size: 20),
                            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          ),
                        ),
                        validator: (val) {
                          final text = val?.trim() ?? '';
                          if (text.isEmpty) return 'Konfirmasi password wajib diisi';
                          if (text != _newPassController.text.trim()) {
                            return 'Konfirmasi password tidak cocok';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          key: const Key('recovery_save_button'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryDark,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _isSaving ? null : _handleSave,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                )
                              : const Text(
                                  'Simpan Password Baru',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.textSecondary,
                          minimumSize: const Size.fromHeight(44),
                        ),
                        onPressed: _isSaving ? null : widget.repository.cancelPasswordRecovery,
                        child: const Text('Batal & Kembali ke Login'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
