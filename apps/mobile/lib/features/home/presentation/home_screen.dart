import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../characters/providers/team_provider.dart';
import '../providers/home_provider.dart';

const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
]);

/// Screen 8 — Home (`Home`, node 1233:7129).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(teamProvider);
    final home = ref.watch(homeProvider);
    final streakLabel = home.streakDays == 1
        ? '1 día explorando'
        : '${home.streakDays} días explorando';
    final streakSubtitle = home.streakDays == 0
        ? '¡Completa tu primera misión! ✨'
        : '¡Sigan brillando! ✨';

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
                            streakLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.headingMedium(fontSize: 21),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            streakSubtitle,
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
                        Opacity(
                          opacity: home.streakDays == 0 ? 0.45 : 1.0,
                          child: Image.asset(
                            'assets/images/streak_flame.png',
                            width: 40,
                            height: 42,
                            fit: BoxFit.contain,
                          ),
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
              // IntrinsicHeight + stretch: both cards grow together when a
              // subtitle wraps to 2 lines on narrow phones.
              IntrinsicHeight(
                child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      subtitle: home.reviewUnlocked
                          ? 'Refuerza lo aprendido'
                          : 'Completa nivel 1',
                      icon: home.reviewUnlocked
                          ? Icons.refresh_rounded
                          : Icons.lock_outline_rounded,
                      iconBg: AppColors.brandPurple,
                      selected: home.selectedMode == GameMode.review,
                      onTap: () {
                        if (!home.reviewUnlocked) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Completa el Nivel 1 de Planeta Familia para desbloquear el modo Repaso.',
                              ),
                            ),
                          );
                          return;
                        }
                        ref
                            .read(homeProvider.notifier)
                            .selectMode(GameMode.review);
                      },
                    ),
                  ),
                ],
                ),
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
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: AppColors.surfaceWhite,
                size: 19,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title shrinks instead of truncating ("Enseña…").
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: AppTypography.buttonLabel(fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(
                      color: AppColors.textLight,
                      fontSize: 11.5,
                    ).copyWith(height: 1.15),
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
    final isCompleted =
        planet.totalLevels > 0 && planet.completedLevels >= planet.totalLevels;
    final borderColor = isCompleted
        ? AppColors.brandYellow
        : (planet.unlocked ? AppColors.brandCyan : AppColors.borderNight);
    final shadowColor = isCompleted
        ? AppColors.brandYellowShadow
        : (planet.unlocked ? AppColors.brandCyanShadow : AppColors.shadowNight);
    final progress = planet.totalLevels == 0
        ? 0.0
        : planet.completedLevels / planet.totalLevels;

    Widget planetImage = Image.asset(
      planet.imageAsset,
      width: 100,
      height: 100,
      fit: BoxFit.contain,
    );

    if (!planet.unlocked && planet.id != 'tiempo') {
      planetImage = ColorFiltered(
        colorFilter: _grayscaleFilter,
        child: Opacity(opacity: 0.72, child: planetImage),
      );
    } else if (planet.unlocked && planet.id == 'tiempo') {
      planetImage = ColorFiltered(
        colorFilter: const ColorFilter.mode(
          AppColors.brandPurpleBright,
          BlendMode.modulate,
        ),
        child: planetImage,
      );
    }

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
              child: isCompleted
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandYellow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'COMPLETADO',
                        style: AppTypography.badgeLabel(
                          color: AppColors.inkNavy,
                          fontSize: 10.5,
                        ),
                      ),
                    )
                  : (planet.unlocked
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
                      : const SizedBox(height: 20)),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  planetImage,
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
                        color: isCompleted
                            ? AppColors.brandYellow
                            : AppColors.brandCyan,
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
