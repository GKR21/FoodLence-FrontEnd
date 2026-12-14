import 'package:flutter/material.dart';
import 'package:foodlence/config/app_colors.dart';
import 'package:foodlence/providers/auth_provider.dart';
import 'package:foodlence/providers/history_provider.dart';
import 'package:foodlence/providers/profile_provider.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:provider/provider.dart';

class RegisterScreen extends StatefulWidget {
  /// Called when the user taps "Back" or "Sign in".
  final VoidCallback onGoToLogin;

  /// Called when the user taps "Create Account".
  final VoidCallback onCreateAccount;

  const RegisterScreen({
    super.key,
    required this.onGoToLogin,
    required this.onCreateAccount,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _agreed = false;
  bool _showPass = false;
  bool _showConfirm = false;
  String? _localError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    final confirm = _confirmCtrl.text;

    if (name.isEmpty) {
      setState(() => _localError = 'Please enter your full name.');
      AppToast.error('Please enter your full name.', context: context);
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _localError = 'Please enter a valid email address.');
      AppToast.error('Please enter a valid email address.', context: context);
      return;
    }
    if (password.length < 8) {
      setState(() => _localError = 'Password must be at least 8 characters.');
      AppToast.error(
        'Password must be at least 8 characters.',
        context: context,
      );
      return;
    }
    if (password != confirm) {
      setState(() => _localError = 'Passwords do not match.');
      AppToast.error('Passwords do not match.', context: context);
      return;
    }
    if (!_agreed) {
      setState(() => _localError = 'Please accept the Terms of Service & Privacy Policy.');
      AppToast.warning(
        'Please accept the Terms of Service & Privacy Policy.',
        context: context,
      );
      return;
    }

    setState(() => _localError = null);
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      email: email,
      password: password,
      displayName: name,
      disclaimerAccepted: _agreed,
    );
    if (!mounted) return;
    if (ok) {
      AppToast.success('Account created! Welcome to FoodLense.');
      await Future.wait([
        context.read<ProfileProvider>().loadProfiles(),
        context.read<HistoryProvider>().loadHistory(),
      ]);
      if (!mounted) return;
      widget.onCreateAccount();
    } else {
      AppToast.error(
        auth.error ?? 'Registration failed. Please try again.',
        context: context,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
    final primaryText = isDark ? Colors.white : AppColors.textDark;
    final secondaryText = isDark ? const Color(0xFF94A3B8) : AppColors.gray;
    final checkBorder = isDark
        ? const Color(0xFF475569)
        : AppColors.checkBorder;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button
              GestureDetector(
                onTap: widget.onGoToLogin,
                behavior: HitTestBehavior.opaque,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back, size: 20, color: AppColors.teal),
                    SizedBox(width: 8),
                    Text(
                      'Back',
                      style: TextStyle(
                        color: AppColors.teal,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'Create account',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Join FoodLense to scan smarter',
                style: TextStyle(fontSize: 15, color: secondaryText),
              ),
              const SizedBox(height: 32),

              // Fields
              _Field(
                label: 'Full name',
                placeholder: 'Heshan Perera',
                controller: _nameCtrl,
                keyboardType: TextInputType.name,
              ),
              const SizedBox(height: 16),
              _Field(
                label: 'Email address',
                placeholder: 'you@example.com',
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              _Field(
                label: 'Password',
                placeholder: 'Min. 8 characters',
                controller: _passCtrl,
                obscure: !_showPass,
                trailing: GestureDetector(
                  onTap: () => setState(() => _showPass = !_showPass),
                  child: Icon(
                    _showPass
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : AppColors.grayLight,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _Field(
                label: 'Confirm password',
                placeholder: 'Re-enter password',
                controller: _confirmCtrl,
                obscure: !_showConfirm,
                trailing: GestureDetector(
                  onTap: () => setState(() => _showConfirm = !_showConfirm),
                  child: Icon(
                    _showConfirm
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : AppColors.grayLight,
                  ),
                ),
              ),

              // Terms checkbox
              const SizedBox(height: 24),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _agreed = !_agreed),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.only(top: 1),
                      decoration: BoxDecoration(
                        color: _agreed ? AppColors.teal : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: _agreed ? AppColors.teal : checkBorder,
                          width: 2,
                        ),
                      ),
                      child: _agreed
                          ? const Icon(
                              Icons.check,
                              size: 13,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            color: secondaryText,
                            fontSize: 13,
                            height: 1.6,
                          ),
                          children: const [
                            TextSpan(text: 'I agree to the '),
                            TextSpan(
                              text: 'Terms of Service',
                              style: TextStyle(
                                color: AppColors.teal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Privacy Policy',
                              style: TextStyle(
                                color: AppColors.teal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Create account button
              const SizedBox(height: 20),
              Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  final err = _localError ?? auth.error;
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
                      _PressableScale(
                        onTap: auth.isLoading ? () {} : _handleRegister,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: auth.isLoading
                                ? AppColors.teal.withValues(alpha: 0.7)
                                : AppColors.teal,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.teal.withValues(alpha: 0.3),
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: auth.isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Create Account',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),

              // Sign in link
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: TextStyle(color: secondaryText, fontSize: 14),
                  ),
                  GestureDetector(
                    onTap: widget.onGoToLogin,
                    child: const Text(
                      'Sign in',
                      style: TextStyle(
                        color: AppColors.teal,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Labeled text field that highlights (teal border, white fill) on focus.
class _Field extends StatefulWidget {
  final String label;
  final String placeholder;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? trailing;

  const _Field({
    required this.label,
    required this.placeholder,
    required this.controller,
    this.obscure = false,
    this.keyboardType,
    this.trailing,
  });

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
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
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: fieldFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: fieldBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: widget.obscure,
                  keyboardType: widget.keyboardType,
                  cursorColor: AppColors.teal,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white : AppColors.textDark,
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    hintText: widget.placeholder,
                    hintStyle: TextStyle(
                      color: isDark
                          ? const Color(0xFF64748B)
                          : AppColors.grayLight,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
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

/// Scales down slightly while pressed (like active:scale-[0.98]).
class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _PressableScale({required this.child, required this.onTap});

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: widget.child,
      ),
    );
  }
}
