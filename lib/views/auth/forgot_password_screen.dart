import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:foodlence/config/app_colors.dart';
import 'package:foodlence/providers/auth_provider.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:provider/provider.dart';

/// Two-step Forgot Password flow powered by Resend 6-digit email OTP.
class ForgotPasswordScreen extends StatefulWidget {
  final VoidCallback onBackToLogin;

  const ForgotPasswordScreen({
    super.key,
    required this.onBackToLogin,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _codeSent = false;
  bool _showNewPass = false;
  bool _showConfirmPass = false;
  String? _localError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    FocusScope.of(context).unfocus();
    final email = _emailCtrl.text.trim();

    if (email.isEmpty || !email.contains('@') || !email.split('@').last.contains('.')) {
      setState(() => _localError = 'Please enter a valid email address.');
      AppToast.error('Please enter a valid email address.', context: context);
      return;
    }
    setState(() => _localError = null);

    final auth = context.read<AuthProvider>();
    final msg = await auth.requestPasswordReset(email: email);
    if (!mounted) return;

    if (msg != null) {
      setState(() => _codeSent = true);
      AppToast.success(msg, context: context);
    } else {
      final err = auth.error ?? 'Could not send verification code.';
      setState(() => _localError = err);
      AppToast.error(err, context: context);
    }
  }

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();
    final email = _emailCtrl.text.trim();
    final otp = _otpCtrl.text.trim();
    final newPassword = _newPassCtrl.text;
    final confirmPassword = _confirmPassCtrl.text;

    if (otp.length != 6 || !RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() => _localError = 'Enter the 6-digit verification code from your email.');
      AppToast.error('Enter the 6-digit verification code.', context: context);
      return;
    }
    if (newPassword.length < 8) {
      setState(() => _localError = 'New password must be at least 8 characters.');
      AppToast.error('New password must be at least 8 characters.', context: context);
      return;
    }
    if (newPassword != confirmPassword) {
      setState(() => _localError = 'Passwords do not match.');
      AppToast.error('Passwords do not match.', context: context);
      return;
    }
    setState(() => _localError = null);

    final auth = context.read<AuthProvider>();
    final msg = await auth.resetPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
    );
    if (!mounted) return;

    if (msg != null) {
      AppToast.success(msg);
      widget.onBackToLogin();
    } else {
      final err = auth.error ?? 'Invalid or expired verification code.';
      setState(() => _localError = err);
      AppToast.error(err, context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
    final primaryText = isDark ? Colors.white : AppColors.textDark;
    final secondaryText = isDark ? const Color(0xFF94A3B8) : AppColors.gray;
    final mutedColor = isDark ? const Color(0xFF64748B) : AppColors.grayLight;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: widget.onBackToLogin,
                behavior: HitTestBehavior.opaque,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back, size: 20, color: AppColors.teal),
                    SizedBox(width: 8),
                    Text(
                      'Back to Sign In',
                      style: TextStyle(
                        color: AppColors.teal,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.lock_reset_rounded,
                  color: AppColors.teal,
                  size: 28,
                ),
              ),
              const SizedBox(height: 20),

              Text(
                _codeSent ? 'Enter verification code' : 'Forgot password?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _codeSent
                    ? 'We sent a 6-digit code to ${_emailCtrl.text.trim()}. Enter it below with your new password.'
                    : 'Enter your registered email address and we will send you a 6-digit verification code.',
                style: TextStyle(
                  fontSize: 14.5,
                  color: secondaryText,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),

              if (!_codeSent) ...[
                _AuthInputField(
                  label: 'Email address',
                  hint: 'you@example.com',
                  controller: _emailCtrl,
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF0FDFA),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFF99F6E4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mark_email_read_outlined,
                        size: 18,
                        color: AppColors.teal,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _emailCtrl.text.trim(),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _codeSent = false;
                            _localError = null;
                          });
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Change',
                          style: TextStyle(
                            color: AppColors.teal,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                _AuthInputField(
                  label: '6-digit verification code',
                  hint: '123456',
                  controller: _otpCtrl,
                  icon: Icons.pin_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                ),
                const SizedBox(height: 16),

                _AuthInputField(
                  label: 'New password',
                  hint: 'Min. 8 characters',
                  controller: _newPassCtrl,
                  icon: Icons.lock_outline_rounded,
                  obscure: !_showNewPass,
                  trailing: GestureDetector(
                    onTap: () => setState(() => _showNewPass = !_showNewPass),
                    child: Icon(
                      _showNewPass
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                      color: mutedColor,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                _AuthInputField(
                  label: 'Confirm new password',
                  hint: 'Re-enter new password',
                  controller: _confirmPassCtrl,
                  icon: Icons.lock_outline_rounded,
                  obscure: !_showConfirmPass,
                  trailing: GestureDetector(
                    onTap: () =>
                        setState(() => _showConfirmPass = !_showConfirmPass),
                    child: Icon(
                      _showConfirmPass
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                      color: mutedColor,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),

              Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  final err = _localError;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (err != null && err.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF450A0A)
                                : const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF7F1D1D)
                                  : const Color(0xFFFECACA),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFDC2626),
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  err,
                                  style: TextStyle(
                                    color: isDark
                                        ? const Color(0xFFFCA5A5)
                                        : const Color(0xFFB91C1C),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      ElevatedButton(
                        onPressed: auth.isLoading
                            ? null
                            : (_codeSent ? _resetPassword : _sendCode),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: auth.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _codeSent
                                    ? 'Reset Password'
                                    : 'Send Verification Code',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                      if (_codeSent) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Didn't receive the code? ",
                              style: TextStyle(
                                color: secondaryText,
                                fontSize: 13.5,
                              ),
                            ),
                            GestureDetector(
                              onTap: auth.isLoading ? null : _sendCode,
                              child: const Text(
                                'Resend code',
                                style: TextStyle(
                                  color: AppColors.teal,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthInputField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData icon;
  final bool obscure;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  const _AuthInputField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.icon,
    this.obscure = false,
    this.trailing,
    this.keyboardType,
    this.inputFormatters,
  });

  @override
  State<_AuthInputField> createState() => _AuthInputFieldState();
}

class _AuthInputFieldState extends State<_AuthInputField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final focused = _focus.hasFocus;
    final fieldFill = focused
        ? (isDark ? const Color(0xFF1E293B) : Colors.white)
        : (isDark ? const Color(0xFF1E293B) : AppColors.fill);
    final fieldBorder = focused
        ? AppColors.teal
        : (isDark ? const Color(0xFF334155) : AppColors.border);
    final iconColor = isDark ? const Color(0xFF94A3B8) : AppColors.grayLight;
    final hintColor = isDark ? const Color(0xFF64748B) : AppColors.grayLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            color: isDark ? const Color(0xFFE2E8F0) : AppColors.label,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: fieldFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: fieldBorder),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 18, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: widget.obscure,
                  keyboardType: widget.keyboardType,
                  inputFormatters: widget.inputFormatters,
                  cursorColor: AppColors.teal,
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.textDark,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: widget.hint,
                    hintStyle: TextStyle(color: hintColor),
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 8),
                widget.trailing!,
              ],
            ],
          ),
        ),
      ],
    );
  }
}
