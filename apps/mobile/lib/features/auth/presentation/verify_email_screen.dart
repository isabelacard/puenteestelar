import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../../core/widgets/puente_otp_input.dart';
import '../providers/auth_provider.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.initialCooldown = 60,
    this.autoResend = false,
  });

  final String email;
  final int initialCooldown;
  final bool autoResend;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _otpKey = GlobalKey<PuenteOtpInputState>();
  String _code = '';
  String? _localError;
  String? _infoMessage;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.autoResend && widget.email.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resendCode());
    } else if (widget.initialCooldown > 0) {
      _startCooldown(widget.initialCooldown);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown -= 1);
      }
    });
  }

  String get _targetEmail {
    if (widget.email.isNotEmpty) return widget.email;
    return ref.read(authProvider).pendingVerificationEmail ?? '';
  }

  Future<void> _verify([String? completedCode]) async {
    final code = (completedCode ?? _code).trim();
    if (code.length != 6) {
      setState(() => _localError = 'Ingresa los 6 dígitos que llegaron a tu correo.');
      return;
    }
    final email = _targetEmail;
    if (email.isEmpty) {
      setState(() => _localError = 'No encontramos el correo a verificar.');
      return;
    }

    setState(() {
      _localError = null;
      _infoMessage = null;
    });

    final ok = await ref.read(authProvider.notifier).verifyEmailOtp(
          email: email,
          code: code,
        );
    if (!mounted || !ok) return;

    final completed = ref.read(authProvider).onboardingCompleted;
    context.go(completed ? '/home' : '/onboarding/tutorial');
  }

  Future<void> _resendCode() async {
    final email = _targetEmail;
    if (email.isEmpty || _cooldown > 0) return;

    setState(() {
      _localError = null;
      _infoMessage = null;
    });

    final res =
        await ref.read(authProvider.notifier).resendVerificationOtp(email);
    if (!mounted) return;
    if (res != null) {
      _otpKey.currentState?.clear();
      setState(() {
        _code = '';
        _infoMessage = res.message;
      });
      _startCooldown(res.cooldownSeconds);
    }
  }

  void _goBack() {
    ref.read(authProvider.notifier).clearError();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/auth?tab=signup');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final errorText = _localError ?? auth.errorMessage;
    final targetEmail = _targetEmail;

    return CosmicScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: PuenteIconButton(
                  icon: Icons.chevron_left_rounded,
                  onPressed: _goBack,
                  tooltip: 'Volver',
                ),
              ),
              const SizedBox(height: 18),
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: -20,
                    right: 12,
                    child: Image.asset(
                      'assets/images/sparkle_yellow.png',
                      width: 44,
                      height: 44,
                    ),
                  ),
                  Positioned(
                    bottom: -14,
                    left: 8,
                    child: Image.asset(
                      'assets/images/sparkle_pink.png',
                      width: 40,
                      height: 40,
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        '¡Revisa tu\ncorreo!',
                        textAlign: TextAlign.center,
                        style: AppTypography.displayHero(fontSize: 36),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: Text(
                          'Enviamos un código de 6 dígitos a\n$targetEmail',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySubtitle(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Container(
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
                    Text(
                      'Código de verificación',
                      textAlign: TextAlign.center,
                      style: AppTypography.headingMedium(
                        color: AppColors.inkNavy,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    PuenteOtpInput(
                      key: _otpKey,
                      enabled: !auth.isLoading,
                      onChanged: (value) {
                        setState(() {
                          _code = value;
                          if (_localError != null) _localError = null;
                        });
                      },
                      onCompleted: (value) => _verify(value),
                    ),
                    if (_infoMessage != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brandGreen.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.brandGreenShadow,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          _infoMessage!,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption(
                            color: AppColors.inkNavy,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    if (errorText != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brandPink.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.brandPink,
                            width: 1.5,
                          ),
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
                                errorText,
                                style: AppTypography.caption(
                                  color: AppColors.brandPinkDeepShadow,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    PuenteButton(
                      label: 'Verificar código',
                      isLoading: auth.isLoading,
                      onPressed: _verify,
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: (auth.isLoading || _cooldown > 0)
                            ? null
                            : () {
                                AppHaptics.buttonTap();
                                _resendCode();
                              },
                        child: Text(
                          _cooldown > 0
                              ? 'Reenviar código en ${_cooldown}s'
                              : '¿No llegó? Reenviar código',
                          style: AppTypography.bodyBold(
                            color: _cooldown > 0
                                ? AppColors.textSoft
                                : AppColors.brandPink,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'Revisa también tu carpeta de spam o promociones.',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption(
                    color: AppColors.textLight,
                    fontSize: 12.5,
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
