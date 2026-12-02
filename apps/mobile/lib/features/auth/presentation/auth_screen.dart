import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_segmented_tabs.dart';
import '../../../core/widgets/puente_text_field.dart';
import '../providers/auth_provider.dart';

/// Screens 2 & 3 — Sign Up (`1142:4268`) & Login (`1142:4410`).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({
    super.key,
    this.initialIsSignUp = true,
  });

  final bool initialIsSignUp;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late bool _isSignUp;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String? _localError;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialIsSignUp;
  }

  @override
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIsSignUp != widget.initialIsSignUp) {
      _isSignUp = widget.initialIsSignUp;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _switchTab(bool signUp) {
    setState(() {
      _isSignUp = signUp;
      _localError = null;
    });
    ref.read(authProvider.notifier).clearError();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final phone = _phoneCtrl.text.trim();

    if (_isSignUp && name.length < 2) {
      setState(() => _localError = 'Ingresa tu nombre (mínimo 2 caracteres).');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _localError = 'Ingresa un correo electrónico válido.');
      return;
    }
    if (_isSignUp && password.length < 6) {
      setState(
        () => _localError = 'La contraseña debe tener al menos 6 caracteres.',
      );
      return;
    }
    if (!_isSignUp && password.isEmpty) {
      setState(() => _localError = 'Ingresa tu contraseña.');
      return;
    }

    setState(() => _localError = null);

    if (_isSignUp) {
      final pending = await ref.read(authProvider.notifier).signUp(
            name: name,
            email: email,
            password: password,
            phone: phone,
          );
      if (!mounted || pending == null) return;
      final encoded = Uri.encodeQueryComponent(pending.email);
      context.push(
        '/verify-email?email=$encoded&cooldown=${pending.cooldownSeconds}',
      );
    } else {
      final outcome = await ref.read(authProvider.notifier).login(
            email: email,
            password: password,
          );
      if (!mounted) return;
      if (outcome.status == LoginStatus.needsVerification) {
        final encoded = Uri.encodeQueryComponent(outcome.email ?? email);
        context.push('/verify-email?email=$encoded&autoResend=1');
        return;
      }
      if (outcome.status != LoginStatus.authenticated) return;
      final completed = ref.read(authProvider).onboardingCompleted;
      context.go(completed ? '/home' : '/onboarding/tutorial');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final errorText = _localError ?? auth.errorMessage;

    return CosmicScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
          child: Column(
            children: [
              // Title with floating sparkles
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: _isSignUp ? -14 : -26,
                    left: _isSignUp ? 0 : null,
                    right: _isSignUp ? null : 4,
                    child: Image.asset(
                      'assets/images/sparkle_yellow.png',
                      width: 46,
                      height: 46,
                    ),
                  ),
                  Positioned(
                    bottom: _isSignUp ? -46 : -14,
                    right: _isSignUp ? -6 : null,
                    left: _isSignUp ? null : 10,
                    child: Image.asset(
                      'assets/images/sparkle_pink.png',
                      width: 44,
                      height: 44,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Text(
                          _isSignUp
                              ? '¡Bienvenido\nviajero!'
                              : '¡Hola de\nnuevo!',
                          textAlign: TextAlign.center,
                          style: AppTypography.displayHero(fontSize: 40),
                        ),
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 260),
                          child: Text(
                            _isSignUp
                                ? 'Prepárate para explorar un universo lleno de aprendizaje'
                                : 'Continúa tu misión y descubre nuevas formas de comunicarte.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySubtitle(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              // White rounded card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.inkNavy,
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PuenteSegmentedTabs(
                      isSignUp: _isSignUp,
                      onChanged: _switchTab,
                    ),
                    const SizedBox(height: 16),
                    if (_isSignUp) ...[
                      PuenteTextField(
                        controller: _nameCtrl,
                        icon: Icons.person_outline_rounded,
                        hintText: 'Nombre',
                      ),
                      const SizedBox(height: 12),
                    ],
                    PuenteTextField(
                      controller: _emailCtrl,
                      icon: Icons.mail_outline_rounded,
                      hintText: 'Correo',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    PuenteTextField(
                      controller: _passwordCtrl,
                      icon: Icons.lock_outline_rounded,
                      hintText: 'Contraseña',
                      obscureText: true,
                      textInputAction:
                          _isSignUp ? TextInputAction.next : TextInputAction.done,
                    ),
                    if (_isSignUp) ...[
                      const SizedBox(height: 12),
                      PuenteTextField(
                        controller: _phoneCtrl,
                        icon: Icons.phone_outlined,
                        hintText: 'Número de teléfono',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                      ),
                    ] else ...[
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton(
                          onPressed: auth.isLoading
                              ? null
                              : () {
                                  AppHaptics.buttonTap();
                                  context.push('/forgot-password');
                                },
                          child: Text(
                            '¿Olvidaste tu contraseña?',
                            style: AppTypography.bodyBold(
                              color: AppColors.brandPink,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      _InlineErrorBanner(message: errorText),
                    ],
                    const SizedBox(height: 14),
                    PuenteButton(
                      label: _isSignUp ? 'Registrarme' : 'Ingresar',
                      isLoading: auth.isLoading,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.brandPink.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.brandPink, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.brandPinkShadow,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTypography.caption(
                color: AppColors.brandPinkDeepShadow,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
