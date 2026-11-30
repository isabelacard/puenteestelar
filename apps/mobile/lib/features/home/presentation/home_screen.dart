import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../characters/providers/team_provider.dart';
import '../providers/home_provider.dart';

/// Screen 8 — Home (`Home`, node 1233:7129).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(teamProvider);
    final home = ref.watch(homeProvider);

    return CosmicScaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bienvenidos',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySubtitle(
                            color: AppColors.textLight,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${team.caregiver.name} y ${team.child.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headingLarge(fontSize: 25),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PuenteIconButton(
                    icon: Icons.question_mark_rounded,
                    tooltip: '¿Cómo jugar?',
                    onPressed: () {
                      final modeParam = home.selectedMode == GameMode.review
                          ? 'review'
                          : 'teaching';
                      context.push('/tutorial-help?mode=$modeParam');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Streak card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: AppColors.brandPurple,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.lavenderTrack,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${home.streakDays} días explorando',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.headingMedium(fontSize: 21),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '¡Sigan brillando! ✨',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySubtitle(
                              color: AppColors.surfaceWhite,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${home.streakDays}',
                          style: AppTypography.displayHero(fontSize: 34),
                        ),
                        const SizedBox(width: 8),
                        Image.asset(
                          'assets/images/streak_flame.png',
                          width: 40,
                          height: 42,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Game Modes
              Text(
                'Modos de Juego',
                style: AppTypography.headingMedium(fontSize: 20),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ModeCard(
                      title: 'Enseñanza',
                      subtitle: 'Nuevas palabras',
                      icon: Icons.rocket_launch_rounded,
                      iconBg: AppColors.brandPink,
                      selected: home.selectedMode == GameMode.teaching,
                      onTap: () => ref
                          .read(homeProvider.notifier)
                          .selectMode(GameMode.teaching),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ModeCard(
                      title: 'Repaso',
                      subtitle: 'Completa nivel 1',
                      icon: Icons.refresh_rounded,
                      iconBg: AppColors.brandPurple,
                      selected: home.selectedMode == GameMode.review,
                      onTap: () => ref
                          .read(homeProvider.notifier)
                          .selectMode(GameMode.review),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),

              // Planets carousel
              Text(
                'Tus planetas',
                style: AppTypography.headingMedium(fontSize: 20),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 256,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: home.planets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final planet = home.planets[index];
                    return _PlanetCard(
                      planet: planet,
                      onTap: () {
                        if (planet.unlocked) {
                          context.push('/home/planet/${planet.id}');
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${planet.name}: ${planet.subtitle}',
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandPurple : AppColors.surfaceNight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.lavenderTrack : AppColors.borderNight,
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
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: AppColors.surfaceWhite,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.buttonLabel(fontSize: 15),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(
                      color: AppColors.textLight,
                      fontSize: 11.5,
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

class _PlanetCard extends StatelessWidget {
  const _PlanetCard({
    required this.planet,
    required this.onTap,
  });

  final PlanetModel planet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        planet.unlocked ? AppColors.brandCyan : AppColors.borderNight;
    final shadowColor =
        planet.unlocked ? AppColors.brandCyanShadow : AppColors.shadowNight;
    final progress = planet.totalLevels == 0
        ? 0.0
        : planet.completedLevels / planet.totalLevels;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 202,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceNight,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: borderColor, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: planet.unlocked
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandCyan,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'EN CURSO',
                        style: AppTypography.badgeLabel(
                          color: AppColors.inkNavy,
                          fontSize: 10.5,
                        ),
                      ),
                    )
                  : const SizedBox(height: 20),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    planet.imageAsset,
                    width: 116,
                    height: 116,
                    fit: BoxFit.contain,
                  ),
                  if (!planet.unlocked)
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.nightBg.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.borderNight,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        color: AppColors.surfaceWhite,
                        size: 24,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              planet.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.headingMedium(fontSize: 18),
            ),
            const SizedBox(height: 2),
            Text(
              planet.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.caption(
                color: AppColors.textLight,
                fontSize: 12.5,
              ),
            ),
            const Spacer(),
            if (planet.unlocked)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 9,
                  width: double.infinity,
                  color: AppColors.nightDeep,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.brandCyan,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 9),
          ],
        ),
      ),
    );
  }
}
