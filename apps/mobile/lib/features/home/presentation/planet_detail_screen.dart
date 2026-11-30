import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../providers/home_provider.dart';

/// Screen 9 — Planet Detail (`Detalle Planeta`, node 1292:5690).
class PlanetDetailScreen extends ConsumerWidget {
  const PlanetDetailScreen({
    super.key,
    required this.planetId,
  });

  final String planetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planet = ref.watch(homeProvider).planetById(planetId);
    final levels = planet.levels;

    return CosmicScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 36),
          child: Column(
            children: [
              // Top bar: back button + planet pill + level badge
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        PuenteIconButton(
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Volver',
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/home');
                            }
                          },
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.centerRight,
                              children: [
                                Container(
                                  height: 46,
                                  padding: const EdgeInsets.only(
                                    left: 20,
                                    right: 46,
                                  ),
                                  alignment: Alignment.centerLeft,
                                  decoration: BoxDecoration(
                                    color: AppColors.brandPurple,
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: AppColors.lavenderTrack,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: Text(
                                    planet.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.headingMedium(
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -12,
                                  child: Image.asset(
                                    planet.imageAsset,
                                    width: 54,
                                    height: 54,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandCyan,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.inkNavy,
                          width: 2.5,
                        ),
                      ),
                      child: Text(
                        planet.currentLevelLabel,
                        style: AppTypography.badgeLabel(
                          color: AppColors.inkNavy,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // S-curve winding starry road + 5 level nodes
              SizedBox(
                height: 670,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    // Node centers from top (level 5) to bottom (level 1)
                    final centers = <Offset>[
                      Offset(w * 0.78, 70), // Level 5
                      Offset(w * 0.20, 220), // Level 4
                      Offset(w * 0.80, 365), // Level 3
                      Offset(w * 0.22, 505), // Level 2
                      Offset(w * 0.78, 620), // Level 1
                    ];

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Winding S-road
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _StarRoadPainter(centers: centers),
                          ),
                        ),
                        // Side peeking cyan planet on left
                        Positioned(
                          left: -58,
                          top: 300,
                          child: IgnorePointer(
                            child: Image.asset(
                              'assets/images/planets/planet_side_cyan.png',
                              width: 112,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        // Floating spaceship on right
                        Positioned(
                          right: 12,
                          top: 210,
                          child: IgnorePointer(
                            child: Transform.rotate(
                              angle: 0.24,
                              child: Image.asset(
                                'assets/images/planets/spaceship.png',
                                width: 104,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        // 5 Level nodes (level 5 at top -> level 1 at bottom)
                        for (int i = 0; i < 5; i++)
                          _buildLevelNode(
                            context: context,
                            center: centers[i],
                            level: i < levels.length
                                ? levels[4 - i]
                                : PlanetLevel(
                                    number: 5 - i,
                                    title: 'Nivel ${5 - i}',
                                    description: 'Explora nuevas palabras.',
                                    status: LevelStatus.locked,
                                  ),
                          ),
                      ],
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

  Widget _buildLevelNode({
    required BuildContext context,
    required Offset center,
    required PlanetLevel level,
  }) {
    const double size = 80;
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      child: _LevelNodeButton(
        level: level,
        onTap: () => _showLevelSheet(context, level),
      ),
    );
  }

  void _showLevelSheet(BuildContext context, PlanetLevel level) {
    final isLocked = level.status == LevelStatus.locked;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceNight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: AppColors.borderNight, width: 2),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.borderNight,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Nivel ${level.number}: ${level.title}',
                textAlign: TextAlign.center,
                style: AppTypography.headingLarge(fontSize: 22),
              ),
              const SizedBox(height: 8),
              Text(
                isLocked
                    ? 'Completa el nivel anterior para desbloquear esta misión.'
                    : level.description,
                textAlign: TextAlign.center,
                style: AppTypography.bodySubtitle(),
              ),
              const SizedBox(height: 22),
              PuenteButton(
                label: isLocked ? 'Bloqueado' : 'Comenzar nivel',
                onPressed: isLocked
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Iniciando Nivel ${level.number} — ${level.title}',
                            ),
                          ),
                        );
                      },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LevelNodeButton extends StatelessWidget {
  const _LevelNodeButton({
    required this.level,
    required this.onTap,
  });

  final PlanetLevel level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (fill, shadow, border) = switch (level.status) {
      LevelStatus.completed => (
          AppColors.brandYellow,
          AppColors.brandYellowShadow,
          AppColors.surfaceWhite,
        ),
      LevelStatus.current => (
          AppColors.brandPink,
          AppColors.brandPinkShadow,
          AppColors.surfaceWhite,
        ),
      LevelStatus.locked => (
          AppColors.surfaceNight,
          AppColors.shadowNight,
          AppColors.borderNight,
        ),
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 3),
          boxShadow: [
            BoxShadow(
              color: shadow,
              offset: const Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Glossy top-left shine dot
            Positioned(
              top: 12,
              left: 16,
              child: Container(
                width: 14,
                height: 7,
                transform: Matrix4.rotationZ(-0.55),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite.withValues(
                    alpha: level.status == LevelStatus.locked ? 0.14 : 0.45,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            if (level.status == LevelStatus.locked)
              const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.surfaceWhite,
                size: 32,
              )
            else
              Text(
                '${level.number}',
                style: AppTypography.displayHero(fontSize: 34),
              ),
          ],
        ),
      ),
    );
  }
}

class _StarRoadPainter extends CustomPainter {
  const _StarRoadPainter({required this.centers});

  final List<Offset> centers;

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;

    final path = Path()..moveTo(centers[0].dx, centers[0].dy);
    for (int i = 0; i < centers.length - 1; i++) {
      final p0 = centers[i];
      final p1 = centers[i + 1];
      final midY = (p0.dy + p1.dy) / 2;
      path.cubicTo(p0.dx, midY, p1.dx, midY, p1.dx, p1.dy);
    }

    final roadPaint = Paint()
      ..color = AppColors.roadFill
      ..style = PaintingStyle.stroke
      ..strokeWidth = 44
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, roadPaint);

    final dashPaint = Paint()
      ..color = AppColors.roadDash
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 12;
      while (distance < metric.length - 12) {
        final next = (distance + 12).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dashPaint);
        distance += 28;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StarRoadPainter oldDelegate) => false;
}
