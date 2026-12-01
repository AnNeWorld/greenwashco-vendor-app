import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/auth_controller.dart';
import 'register_view.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import 'package:greenwashco_vendor/core/widgets/app_snack_bar.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;

  void _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() { _emailError = null; _passwordError = null; });

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        if (email.isEmpty) _emailError = 'Email is required';
        if (password.isEmpty) _passwordError = 'Password is required';
      });
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _emailError = 'Please enter a valid email address');
      return;
    }

    await ref.read(authControllerProvider.notifier).login(email, password);

    if (mounted) {
      final authState = ref.read(authControllerProvider);
      if (authState.status == AuthStatus.unauthenticated && authState.error != null) {
        final err = authState.error!;
        final lower = err.toLowerCase();
        if (lower.contains('email') || lower.contains('account') || lower.contains('not found')) {
          setState(() => _emailError = err);
        } else if (lower.contains('password') || lower.contains('incorrect') || lower.contains('credential')) {
          setState(() => _passwordError = err);
        } else {
          AppSnackBar.error(context, err);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryMid, AppColors.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Background decorations
            Positioned(
              top: -50,
              right: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ).animate().scale(duration: 1.seconds, curve: Curves.easeOut),
            ),
            Positioned(
              top: 150,
              left: -80,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ).animate().scale(duration: 1.seconds, delay: 200.ms, curve: Curves.easeOut),
            ),

            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),
                  Column(
                    children: [
                      Container(
                        height: 68,
                        width: 68,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            )
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(0.8, 0.8)),
                      const SizedBox(height: 10),
                      const Text(
                        'GreenWashCo RETAILER',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Floating card
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: AppRadius.topSheet,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 30,
                            offset: Offset(0, -10),
                          )
                        ],
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Welcome Back',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: AppColors.slate800,
                                letterSpacing: -0.5,
                              ),
                            ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.05, end: 0),
                            const SizedBox(height: 4),
                            const Text(
                              'Secure access to your vendor console',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.slate500,
                                fontWeight: FontWeight.w500,
                              ),
                            ).animate().fadeIn(delay: 300.ms),
                            const SizedBox(height: 24),

                            _buildInputLabel('EMAIL ADDRESS'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              onChanged: (_) { if (_emailError != null) setState(() => _emailError = null); },
                              decoration: _buildInputDecoration(
                                hint: 'vendor@greenwashco.in',
                                icon: Icons.alternate_email_rounded,
                                errorText: _emailError,
                              ),
                            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1, end: 0),
                            const SizedBox(height: 16),

                            _buildInputLabel('PASSWORD'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              onChanged: (_) { if (_passwordError != null) setState(() => _passwordError = null); },
                              decoration: _buildInputDecoration(
                                hint: '••••••••',
                                icon: Icons.lock_outline_rounded,
                                errorText: _passwordError,
                                suffix: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.slate400,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      setState(() => _obscurePassword = !_obscurePassword),
                                ),
                              ),
                            ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1, end: 0),

                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _showForgotPasswordDialog,
                                child: const Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    color: AppColors.primaryMid,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ).animate().fadeIn(delay: 600.ms),
                            ),

                            const SizedBox(height: 20),

                            // Login button
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [AppColors.primaryMid, AppColors.primary],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: AppRadius.xl2Br,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primaryMid.withValues(alpha: 0.4),
                                      blurRadius: 16,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: isLoading ? null : _login,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    foregroundColor: Colors.white,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: AppRadius.xl2Br),
                                  ),
                                  child: isLoading
                                      ? const SizedBox(
                                          height: 24,
                                          width: 24,
                                          child: CircularProgressIndicator(
                                              color: Colors.white, strokeWidth: 3),
                                        )
                                      : const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'SIGN IN',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1,
                                              ),
                                            ),
                                            SizedBox(width: 12),
                                            Icon(Icons.arrow_forward_rounded, size: 22),
                                          ],
                                        ),
                                ),
                              ),
                            ).animate().fadeIn(delay: 700.ms).scale(
                                begin: const Offset(0.95, 0.95), end: const Offset(1, 1)),

                            const SizedBox(height: 16),

                            // Register link
                            Center(
                              child: GestureDetector(
                                onTap: () => SafeNav.push(
                                  context,
                                  MaterialPageRoute(
                                    settings: const RouteSettings(name: 'RegisterView'),
                                    builder: (_) => const RegisterView(),
                                  ),
                                ),
                                child: RichText(
                                  text: const TextSpan(
                                    text: "Don't have an account? ",
                                    style: TextStyle(color: AppColors.slate500, fontSize: 14),
                                    children: [
                                      TextSpan(
                                        text: 'Register Shop',
                                        style: TextStyle(
                                          color: AppColors.primaryMid,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ).animate().fadeIn(delay: 800.ms),

                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: AppColors.slate500,
        letterSpacing: 1.2,
      ),
    );
  }

  InputDecoration _buildInputDecoration(
      {required String hint, required IconData icon, Widget? suffix, String? errorText}) {
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      prefixIcon: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Icon(icon, size: 20,
            color: AppColors.primaryMid.withValues(alpha: 0.5)),
      ),
      suffixIcon: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: suffix,
      ),
      filled: true,
      fillColor: AppColors.backgroundSoft,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.xl2Br,
        borderSide: const BorderSide(color: AppColors.slate200, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.xl2Br,
        borderSide: const BorderSide(color: AppColors.primaryMid, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.xl2Br,
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.xl2Br,
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      hintStyle: const TextStyle(
          color: AppColors.slate400, fontWeight: FontWeight.bold),
    );
  }

  void _showForgotPasswordDialog() {
    SafeNav.showDlg(
      context,
      (context) => const ForgotPasswordDialog(),
      key: 'ForgotPasswordDialog',
      barrierDismissible: false,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Forgot Password Dialog
// ─────────────────────────────────────────────────────────────────────────────

class ForgotPasswordDialog extends ConsumerStatefulWidget {
  const ForgotPasswordDialog({super.key});

  @override
  ConsumerState<ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<ForgotPasswordDialog> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _otpSent = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _sendOtp() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      AppSnackBar.error(context, 'Please enter your email address');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      AppSnackBar.error(context, 'Please enter a valid email address');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res =
          await ref.read(authControllerProvider.notifier).forgotPassword(email);
      if (res['success'] == true) {
        setState(() => _otpSent = true);
        if (mounted) AppSnackBar.success(context, res['message'] ?? 'OTP sent to your email');
      } else {
        if (mounted) AppSnackBar.error(context, res['message'] ?? 'Failed to send OTP. Please check your email.');
      }
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _resetPassword() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();
    final newPassword = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (otp.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      AppSnackBar.error(context, 'All fields are required');
      return;
    }
    if (newPassword.length < 6) {
      AppSnackBar.error(context, 'Password must be at least 6 characters');
      return;
    }
    if (newPassword != confirmPassword) {
      AppSnackBar.error(context, 'Passwords do not match');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await ref
          .read(authControllerProvider.notifier)
          .resetPassword(email, otp, newPassword);
      if (res['success'] == true) {
        if (mounted) {
          AppSnackBar.success(context, res['message'] ?? 'Password reset successfully');
          Navigator.of(context).pop();
        }
      } else {
        if (mounted) AppSnackBar.error(context, res['message'] ?? 'Invalid OTP or password reset failed.');
      }
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.xl4Br),
      elevation: 10,
      backgroundColor: Colors.white,
      child: Container(
        padding: const EdgeInsets.all(28),
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _otpSent ? 'Reset Password' : 'Forgot Password',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.slate800,
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _isLoading ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.slate400,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _otpSent
                    ? 'Enter the 6-digit verification code and your new password.'
                    : 'Enter your email address to receive an OTP verification code.',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.slate500,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              if (!_otpSent) ...[
                _buildFieldLabel('EMAIL ADDRESS'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  decoration: _buildInputDecoration(
                    hint: 'retailer@example.com',
                    icon: Icons.alternate_email_rounded,
                  ),
                ),
                const SizedBox(height: 28),
                _buildActionButton(
                  onPressed: _isLoading ? null : _sendOtp,
                  label: 'SEND OTP',
                  isLoading: _isLoading,
                ),
              ] else ...[
                _buildFieldLabel('OTP CODE'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 4),
                  decoration: _buildInputDecoration(
                    hint: '123456',
                    icon: Icons.lock_clock_outlined,
                  ),
                ),
                const SizedBox(height: 16),
                _buildFieldLabel('NEW PASSWORD'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  decoration: _buildInputDecoration(
                    hint: '••••••••',
                    icon: Icons.lock_outline_rounded,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.slate400,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _buildFieldLabel('CONFIRM NEW PASSWORD'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  decoration: _buildInputDecoration(
                    hint: '••••••••',
                    icon: Icons.lock_outline_rounded,
                    suffix: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.slate400,
                        size: 20,
                      ),
                      onPressed: () => setState(
                          () => _obscureConfirmPassword = !_obscureConfirmPassword),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _buildActionButton(
                  onPressed: _isLoading ? null : _resetPassword,
                  label: 'RESET PASSWORD',
                  isLoading: _isLoading,
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed:
                        _isLoading ? null : () => setState(() => _otpSent = false),
                    child: const Text(
                      'Back to Email',
                      style: TextStyle(
                        color: AppColors.primaryMid,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: AppColors.slate500,
        letterSpacing: 1.2,
      ),
    );
  }

  InputDecoration _buildInputDecoration(
      {required String hint, required IconData icon, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Icon(icon, size: 20,
            color: AppColors.primaryMid.withValues(alpha: 0.5)),
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.backgroundSoft,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.lgBr,
        borderSide: const BorderSide(color: AppColors.slate200, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.lgBr,
        borderSide: const BorderSide(color: AppColors.primaryMid, width: 2),
      ),
      hintStyle: const TextStyle(
          color: AppColors.slate400, fontWeight: FontWeight.bold, fontSize: 13),
    );
  }

  Widget _buildActionButton(
      {required VoidCallback? onPressed,
      required String label,
      required bool isLoading}) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryMid, AppColors.primary],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: AppRadius.lgBr,
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBr),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child:
                    CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
      ),
    );
  }
}
