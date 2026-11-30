import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../../core/widgets/puente_text_field.dart';
import '../providers/auth_provider.dart';

/// Screen 4 — Forgot Password (`1246:4357`).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    final target = _emailCtrl.text.trim();
    if (!target.contains('@') || !target.contains('.')) {
      setState(() => _localError = 'Ingresa un correo electrónico válido.');
      return;
    }
    setState(() => _localError = null);

    final message =
        await ref.read(authProvider.notifier).sendPasswordReset(target);
    if (!mounted) return;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  void _goBackToLogin() {
    ref.read(authProvider.notifier).clearError();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/auth?tab=login');
    }
  }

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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PuenteIconButton(
                      icon: Icons.chevron_left_rounded,
                      onPressed: _goBackToLogin,
                      tooltip: 'Volver',
                    ),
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
                            '¿Olvidaste tu\ncontraseña?',
                            textAlign: TextAlign.center,
                            style: AppTypography.displayHero(fontSize: 34),
                          ),
                          const SizedBox(height: 14),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: Text(
                              'No pasa nada. Escribe tu correo y te enviamos un enlace para crear una nueva.',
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
                        PuenteTextField(
                          controller: _emailCtrl,
                          icon: Icons.mail_outline_rounded,
                          hintText: 'Correo',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                        ),
                        if (errorText != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            errorText,
                            style: AppTypography.caption(
                              color: AppColors.brandPinkDeepShadow,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        PuenteButton(
                          label: 'Enviar enlace',
                          isLoading: auth.isLoading,
                          onPressed: _sendLink,
                        ),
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
                          onTap: _goBackToLogin,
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
