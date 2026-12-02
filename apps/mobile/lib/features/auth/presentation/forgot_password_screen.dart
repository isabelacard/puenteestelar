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
import '../../../core/widgets/puente_step_indicator.dart';
import '../../../core/widgets/puente_text_field.dart';
import '../providers/auth_provider.dart';

/// Screen 4 — 3-step Forgot Password with 6-digit OTP (`1246:4357`).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _otpKey = GlobalKey<PuenteOtpInputState>();

  int _step = 1; // 1 = email, 2 = 6-digit OTP, 3 = new password
  String _otpCode = '';
  String? _resetToken;
  String? _localError;
  String? _infoMessage;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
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

  Future<void> _sendCode({bool isResend = false}) async {
    final target = _emailCtrl.text.trim();
    if (!target.contains('@') || !target.contains('.')) {
      setState(() => _localError = 'Ingresa un correo electrónico válido.');
      return;
    }
    if (isResend && _cooldown > 0) return;

    setState(() {
      _localError = null;
      _infoMessage = null;
    });

    final res = await ref.read(authProvider.notifier).sendPasswordReset(target);
    if (!mounted || res == null) return;

    if (isResend) {
      _otpKey.currentState?.clear();
    }
    setState(() {
      _step = 2;
      _otpCode = '';
      _infoMessage = res.message;
    });
    _startCooldown(res.cooldownSeconds);
  }

  Future<void> _verifyOtp([String? completedCode]) async {
    final code = (completedCode ?? _otpCode).trim();
    if (code.length != 6) {
      setState(() => _localError = 'Ingresa los 6 dígitos que llegaron a tu correo.');
      return;
    }

    setState(() {
      _localError = null;
      _infoMessage = null;
    });

    final token = await ref.read(authProvider.notifier).verifyResetOtp(
          email: _emailCtrl.text.trim(),
          code: code,
        );
    if (!mounted || token == null) return;

    setState(() {
      _resetToken = token;
      _step = 3;
    });
  }

  Future<void> _saveNewPassword() async {
    final password = _passwordCtrl.text;
    final confirm = _confirmPasswordCtrl.text;

    if (password.length < 6) {
      setState(
        () => _localError = 'La contraseña debe tener al menos 6 caracteres.',
      );
      return;
    }
    if (password != confirm) {
      setState(() => _localError = 'Las contraseñas no coinciden.');
      return;
    }
    if (_resetToken == null || _resetToken!.isEmpty) {
      setState(() => _localError = 'Vuelve a verificar tu código OTP.');
      return;
    }

    setState(() {
      _localError = null;
      _infoMessage = null;
    });

    final message = await ref.read(authProvider.notifier).completePasswordReset(
          resetToken: _resetToken!,
          newPassword: password,
        );
    if (!mounted || message == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    _goBackToLogin();
  }

  void _handleBack() {
    ref.read(authProvider.notifier).clearError();
    if (_step > 1) {
      setState(() {
        _step -= 1;
        _localError = null;
        _infoMessage = null;
      });
      return;
    }
    _goBackToLogin();
  }

  void _goBackToLogin() {
    ref.read(authProvider.notifier).clearError();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/auth?tab=login');
    }
  }

  String get _heroTitle => switch (_step) {
        1 => '¿Olvidaste tu\ncontraseña?',
        2 => 'Ingresa tu\ncódigo',
        _ => 'Crea tu nueva\ncontraseña',
      };

  String get _heroSubtitle => switch (_step) {
        1 => 'No pasa nada. Escribe tu correo y te enviamos un código de 6 dígitos.',
        2 => 'Revisa tu bandeja en ${_emailCtrl.text.trim()} y escribe el código.',
        _ => 'Elige una contraseña segura de al menos 6 caracteres para volver a tu nave.',
      };

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final errorText = _localError ?? auth.errorMessage;

    return CosmicScaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -60,
            bottom: -48,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/ufo_alien.png',
                width: 300,
                fit: BoxFit.contain,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      PuenteIconButton(
                        icon: Icons.chevron_left_rounded,
                        onPressed: _handleBack,
                        tooltip: 'Volver',
                      ),
                      PuenteStepIndicator(currentStep: _step, totalSteps: 3),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: -22,
                        right: 12,
                        child: Image.asset(
                          'assets/images/sparkle_yellow.png',
                          width: 44,
                          height: 44,
                        ),
                      ),
                      Positioned(
                        bottom: 36,
                        left: 6,
                        child: Image.asset(
                          'assets/images/sparkle_pink.png',
                          width: 42,
                          height: 42,
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            _heroTitle,
                            textAlign: TextAlign.center,
                            style: AppTypography.displayHero(fontSize: 34),
                          ),
                          const SizedBox(height: 14),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 290),
                            child: Text(
                              _heroSubtitle,
                              textAlign: TextAlign.center,
                              style: AppTypography.bodySubtitle(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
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
                        if (_step == 1) ...[
                          PuenteTextField(
                            controller: _emailCtrl,
                            icon: Icons.mail_outline_rounded,
                            hintText: 'Correo',
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                          ),
                        ] else if (_step == 2) ...[
                          PuenteOtpInput(
                            key: _otpKey,
                            enabled: !auth.isLoading,
                            onChanged: (value) {
                              setState(() {
                                _otpCode = value;
                                if (_localError != null) _localError = null;
                              });
                            },
                            onCompleted: (value) => _verifyOtp(value),
                          ),
                        ] else ...[
                          PuenteTextField(
                            controller: _passwordCtrl,
                            icon: Icons.lock_outline_rounded,
                            hintText: 'Nueva contraseña',
                            obscureText: true,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 12),
                          PuenteTextField(
                            controller: _confirmPasswordCtrl,
                            icon: Icons.lock_reset_rounded,
                            hintText: 'Confirmar contraseña',
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                          ),
                        ],
                        if (_infoMessage != null && _step == 2) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.brandCyan.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.brandCyanShadow,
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
                          const SizedBox(height: 12),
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
                            child: Text(
                              errorText,
                              style: AppTypography.caption(
                                color: AppColors.brandPinkDeepShadow,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        PuenteButton(
                          label: switch (_step) {
                            1 => 'Enviar código',
                            2 => 'Verificar código',
                            _ => 'Guardar contraseña',
                          },
                          isLoading: auth.isLoading,
                          onPressed: switch (_step) {
                            1 => () => _sendCode(),
                            2 => _verifyOtp,
                            _ => _saveNewPassword,
                          },
                        ),
                        if (_step == 2) ...[
                          const SizedBox(height: 10),
                          Center(
                            child: TextButton(
                              onPressed: (auth.isLoading || _cooldown > 0)
                                  ? null
                                  : () {
                                      AppHaptics.buttonTap();
                                      _sendCode(isResend: true);
                                    },
                              child: Text(
                                _cooldown > 0
                                    ? 'Reenviar código en ${_cooldown}s'
                                    : 'Reenviar código',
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
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '¿Ya la recordaste? ',
                          style: AppTypography.bodySubtitle(
                            color: AppColors.surfaceWhite,
                            fontSize: 14,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            AppHaptics.buttonTap();
                            _goBackToLogin();
                          },
                          child: Text(
                            'Inicia sesión',
                            style: AppTypography.bodyBold(
                              color: AppColors.brandPink,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
