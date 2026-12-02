import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../../core/widgets/tutorial_video_card.dart';
import '../providers/home_provider.dart';

/// Screens 15 & 16 — Tutorial Help (`Tuto Enseñanza` 1401:11955 & `Tuto Repaso` 1401:13856).
class TutorialHelpScreen extends StatefulWidget {
  const TutorialHelpScreen({
    super.key,
    this.initialMode = GameMode.teaching,
  });

  final GameMode initialMode;

  @override
  State<TutorialHelpScreen> createState() => _TutorialHelpScreenState();
}

class _TutorialHelpScreenState extends State<TutorialHelpScreen> {
  late GameMode _mode;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  Widget build(BuildContext context) {
    final isTeaching = _mode == GameMode.teaching;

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
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PuenteIconButton(
                      icon: Icons.close_rounded,
                      variant: PuenteIconButtonVariant.pink,
                      tooltip: 'Cerrar',
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '¿Cómo jugar?',
                    textAlign: TextAlign.center,
                    style: AppTypography.displayHero(fontSize: 36),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: Text(
                      isTeaching
                          ? 'En el modo enseñanza ampliarás tu vocabulario y descubrirás nuevas palabras.'
                          : 'En el modo Repaso recordarás el vocabulario aprendido durante tu viaje.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySubtitle(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TutorialVideoCard(
                    videoAssetPath: isTeaching
                        ? 'assets/videos/tutorial_ensenanza.mp4'
                        : 'assets/videos/tutorial_repaso.mp4',
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: _TutorialModePill(
                          label: 'Enseñanza',
                          icon: Icons.rocket_launch_rounded,
                          iconBg: AppColors.brandPink,
                          active: isTeaching,
                          onTap: () =>
                              setState(() => _mode = GameMode.teaching),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TutorialModePill(
                          label: 'Repaso',
                          icon: Icons.refresh_rounded,
                          iconBg: AppColors.brandPurple,
                          active: !isTeaching,
                          onTap: () => setState(() => _mode = GameMode.review),
                        ),
                      ),
                    ],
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

class _TutorialModePill extends StatelessWidget {
  const _TutorialModePill({
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconBg;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.buttonTap();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.brandPurple : AppColors.surfaceNight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.lavenderTrack : AppColors.borderNight,
            width: 2.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowNight,
              offset: Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.surfaceWhite, size: 19),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Modo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(
                      color: AppColors.textLight,
                      fontSize: 12,
                    ),
                  ),
                  // Shrinks instead of truncating ("Enseña…") on narrow phones.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTypography.buttonLabel(fontSize: 15.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
