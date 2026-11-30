import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_step_indicator.dart';
import '../../../core/widgets/tutorial_video_card.dart';

/// Screen 5 — Onboarding Tutorial Step 1/3 (`Tutorial`, node 1142:4605).
class OnboardingTutorialScreen extends StatelessWidget {
  const OnboardingTutorialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CosmicScaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -36,
            bottom: -36,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/ringed_planet.png',
                width: 230,
                fit: BoxFit.contain,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 34, 24, 140),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const PuenteStepIndicator(currentStep: 1),
                  const SizedBox(height: 22),
                  Text(
                    '¿Cómo jugar?',
                    textAlign: TextAlign.center,
                    style: AppTypography.displayHero(fontSize: 36),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      'Observa el tutorial para comprender la dinámica del juego.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySubtitle(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const TutorialVideoCard(
                    videoAssetPath: 'assets/videos/tutorial_onboarding.mp4',
                  ),
                  const SizedBox(height: 28),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: PuenteButton(
                      label: 'Siguiente',
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: () => context.go('/onboarding/caregiver'),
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
