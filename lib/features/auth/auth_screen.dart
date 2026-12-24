import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/aura_colors.dart';
import 'auth_repository.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.isModal = false});

  final bool isModal;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isRegister = false;
  bool _obscurePassword = true;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    HapticFeedback.mediumImpact();
    final notifier = ref.read(authProvider.notifier);
    final ok = _isRegister
        ? await notifier.register(
            displayName: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          )
        : await notifier.signIn(_emailCtrl.text, _passwordCtrl.text);

    if (!mounted) return;
    if (ok && widget.isModal) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _forgotPassword() async {
    final err = await ref
        .read(authProvider.notifier)
        .sendPasswordReset(_emailCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'Password reset link prepared for ${_emailCtrl.text.trim()}.',
        ),
      ),
    );
  }

  Future<void> _guest() async {
    HapticFeedback.lightImpact();
    await ref.read(authProvider.notifier).continueAsGuest();
    if (!mounted) return;
    if (widget.isModal) {
      Navigator.of(context).pop(true);
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AuraColors.textSecondary, fontSize: 13),
      prefixIcon: Icon(icon, size: 19, color: AuraColors.lavender),
      suffixIcon: suffix,
      filled: true,
      fillColor: AuraColors.surfaceGlass,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AuraColors.surfaceBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AuraColors.lavender),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Λ U R Λ',
                    style: TextStyle(
                      fontSize: 15,
                      letterSpacing: 6,
                      color: AuraColors.pearlescent,
                    ),
                  ),
                  if (widget.isModal)
                    IconButton(
                      tooltip: 'Close sign in',
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(
                        Icons.close,
                        color: AuraColors.textSecondary,
                      ),
                    ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 28),
                      Text(
                        _isRegister ? 'Create Your Aura' : 'Welcome Back',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isRegister
                            ? 'Save custom scenes, daily streaks, mood journals & subscription status across sessions.'
                            : 'Sign in to access your adaptive scenes, streaks & personalized rhythm.',
                        style: const TextStyle(
                          color: AuraColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AuraColors.surfaceGlass,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AuraColors.surfaceBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _SegmentTab(
                                label: 'Sign In',
                                active: !_isRegister,
                                onTap: () =>
                                    setState(() => _isRegister = false),
                              ),
                            ),
                            Expanded(
                              child: _SegmentTab(
                                label: 'Create Account',
                                active: _isRegister,
                                onTap: () => setState(() => _isRegister = true),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_isRegister) ...[
                        TextField(
                          controller: _nameCtrl,
                          textCapitalization: TextCapitalization.words,
                          style: const TextStyle(color: AuraColors.pearlescent),
                          decoration: _fieldDecoration(
                            label: 'Full name',
                            icon: Icons.person_outline,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        style: const TextStyle(color: AuraColors.pearlescent),
                        decoration: _fieldDecoration(
                          label: 'Email address',
                          icon: Icons.mail_outline,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        style: const TextStyle(color: AuraColors.pearlescent),
                        decoration: _fieldDecoration(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          suffix: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 19,
                              color: AuraColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      if (!_isRegister) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgotPassword,
                            child: const Text(
                              'Forgot password?',
                              style: TextStyle(
                                color: AuraColors.lavender,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (auth.errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0x28FF6B6B),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0x66FF6B6B),
                            ),
                          ),
                          child: Text(
                            auth.errorMessage!,
                            style: const TextStyle(
                              color: Color(0xFFFFC1C1),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AuraColors.pearlescent,
                            foregroundColor: AuraColors.obsidian,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(32),
                            ),
                          ),
                          onPressed: auth.isBusy ? null : _submit,
                          child: Text(
                            auth.isBusy
                                ? 'Please wait...'
                                : (_isRegister ? 'Create Account' : 'Sign In'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: auth.isBusy ? null : _guest,
                          child: const Text(
                            'Continue as Guest',
                            style: TextStyle(
                              color: AuraColors.textSecondary,
                              fontSize: 13.5,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Center(
                        child: Text(
                          'Local-first privacy: credentials & preferences stay on your device until cloud sync is enabled.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AuraColors.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? AuraColors.lavender.withValues(alpha: 0.22)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active ? AuraColors.pearlescent : AuraColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
