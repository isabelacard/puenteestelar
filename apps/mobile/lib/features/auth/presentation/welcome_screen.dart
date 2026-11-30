import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../providers/auth_provider.dart';

/// Screen 1 — Welcome (`welcome`, node 1146:7356).
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRestoring = ref.watch(authProvider).isRestoringSession;

    return ResponsiveMobileFrame(
      child: Scaffold(
        backgroundColor: AppColors.cosmicBg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/welcome_bg.png',
              fit: BoxFit.cover,
            ),
            // Bottom-anchored alien gang illustration
            Positioned(
              left: -4,
              right: -4,
              bottom: 0,
              child: Image.asset(
                'assets/images/alien_gang.png',
                fit: BoxFit.fitWidth,
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        SizedBox(height: constraints.maxHeight * 0.16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 325),
                          child: Image.asset(
                            'assets/images/logo_puente_estelar.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: 258,
                          child: PuenteButton(
                            label: 'Comenzar',
                            trailingIcon: Icons.arrow_forward_rounded,
                            isLoading: isRestoring,
                            onPressed: () => context.go('/auth?tab=signup'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
