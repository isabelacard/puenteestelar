import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/storage/planet_intro_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/alien_avatar.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../../characters/domain/avatar_catalog.dart';
import '../../characters/domain/character_model.dart';
import '../providers/home_provider.dart';
import 'widgets/planet_intro_modal.dart';

/// Screen 9 — Planet Detail (`Detalle Planeta`, node 1292:5690).
class PlanetDetailScreen extends ConsumerStatefulWidget {
  const PlanetDetailScreen({
    super.key,
    required this.planetId,
  });

  final String planetId;

  @override
  ConsumerState<PlanetDetailScreen> createState() => _PlanetDetailScreenState();
}

class _PlanetDetailScreenState extends ConsumerState<PlanetDetailScreen> {
  // Figma frame size; the whole map is laid out on this canvas and scaled
  // to the device width so the road, nodes and decorations stay aligned.
  static const double _designWidth = 393;
  static const double _designHeight = 852;

  /// Level nodes from the design, level 1 first: (left, top, size).
  static const List<(double, double, double)> _nodeSlots = [
    (265, 732, 81), // Level 1
    (45.5, 604, 80), // Level 2
    (278.5, 471, 80), // Level 3
    (38.5, 325, 80), // Level 4
    (269.5, 159, 80), // Level 5
  ];

  String? _checkedIntroPlanetId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowPlanetIntro());
  }

  @override
  void didUpdateWidget(covariant PlanetDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.planetId != widget.planetId) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _maybeShowPlanetIntro(),
      );
    }
  }

  Future<void> _maybeShowPlanetIntro() async {
    if (!mounted || _checkedIntroPlanetId == widget.planetId) return;
    _checkedIntroPlanetId = widget.planetId;

    final planet = ref.read(homeProvider).planetById(widget.planetId);
    if (planet.introVideoAsset == null) return;

    final userId = ref.read(authProvider).userId ?? 'guest';
    final storage = ref.read(planetIntroStorageProvider);
    final seen = await storage.hasSeen(userId: userId, planetId: planet.id);
    if (seen || !mounted) return;

    await storage.markSeen(userId: userId, planetId: planet.id);
    if (!mounted) return;
    await showPlanetIntroModal(context, planet: planet, isFirstVisit: true);
  }

  @override
  Widget build(BuildContext context) {
    final planet = ref.watch(homeProvider).planetById(widget.planetId);
    final levels = planet.levels;

    return ResponsiveMobileFrame(
      child: Scaffold(
        backgroundColor: AppColors.cosmicBg,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final scale = constraints.maxWidth / _designWidth;
            return SingleChildScrollView(
              child: SizedBox(
                width: constraints.maxWidth,
                height: _designHeight * scale,
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox(
                    width: _designWidth,
                    height: _designHeight,
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        // fondo (1292:5691)
                        Positioned(
                          left: 0,
                          top: 0,
                          child: SvgPicture.asset(
                            'assets/images/planets/detail_bg.svg',
                            width: 409.23,
                            height: 851.847,
                          ),
                        ),
                        // Road body (1292:5821)
                        Positioned(
                          left: (_designWidth - 300) / 2 + 0.5,
                          top: _designHeight * 0.2195,
                          child: SvgPicture.asset(
                            'assets/images/planets/detail_road.svg',
                            width: 300,
                            height: 594,
                          ),
                        ),
                        // Road dashes (1291:5623)
                        Positioned(
                          left: _designWidth * 0.173,
                          top: _designHeight * 0.2465,
                          child: SvgPicture.asset(
                            'assets/images/planets/detail_road_dashes.svg',
                            width: 260.096,
                            height: 749,
                          ),
                        ),
                        // Cyan planet peeking from the left (1292:5825)
                        Positioned(
                          left: -63,
                          top: 447,
                          width: 116,
                          height: 108,
                          child: IgnorePointer(
                            child: ClipRect(
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned(
                                    left: -116 * 1.0965,
                                    top: -108 * 1.1506,
                                    width: 116 * 3.0073,
                                    height: 108 * 2.1506,
                                    child: Image.asset(
                                      'assets/images/planets/planets_sheet.png',
                                      fit: BoxFit.fill,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Spaceship (1292:5739)
                        Positioned(
                          left: _designWidth * 0.6896,
                          top: _designHeight * 0.4026,
                          width: _designWidth * (1 - 0.0295 - 0.6896),
                          height: _designHeight * (1 - 0.4026 - 0.5002),
                          child: IgnorePointer(
                            child: Center(
                              child: Transform.rotate(
                                angle: 22.78 * math.pi / 180,
                                child: SvgPicture.asset(
                                  'assets/images/planets/detail_spaceship.svg',
                                  width: 99.5463,
                                  height: 48.0707,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Level nodes
                        for (int i = 0; i < _nodeSlots.length; i++)
                          Positioned(
                            left: _nodeSlots[i].$1,
                            top: _nodeSlots[i].$2,
                            child: _LevelNodeButton(
                              size: _nodeSlots[i].$3,
                              level: _levelAt(levels, i + 1),
                              onTap: () => _showLevelSheet(
                                context,
                                _levelAt(levels, i + 1),
                                isReview: ref.read(selectedModeProvider) ==
                                    GameMode.review,
                              ),
                            ),
                          ),
                        // Back button (1291:5568)
                        Positioned(
                          left: 24,
                          top: 75,
                          child: PuenteIconButton(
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
                        ),
                        // Planet name pill (1292:5733)
                        Positioned(
                          left: (_designWidth - 190) / 2 + 0.5,
                          top: 75,
                          width: 190,
                          height: 46,
                          child: Container(
                            padding: const EdgeInsets.only(left: 31, right: 32),
                            alignment: Alignment.centerLeft,
                            decoration: BoxDecoration(
                              color: AppColors.brandPurple,
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: AppColors.lavenderTrack,
                                width: 2.5,
                              ),
                            ),
                            // Shrinks instead of truncating long names.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                planet.name,
                                maxLines: 1,
                                style: AppTypography.headingMedium(
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Planet icon overlapping the pill end (1292:5736)
                        Positioned(
                          left: 265,
                          top: 68,
                          width: 54,
                          height: 56,
                          child: Image.asset(
                            planet.imageAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                        // Replay planet intro video button (when available)
                        if (planet.introVideoAsset != null)
                          Positioned(
                            right: 20,
                            top: 75,
                            child: PuenteIconButton(
                              icon: Icons.play_arrow_rounded,
                              tooltip: 'Ver seña del planeta',
                              onPressed: () => showPlanetIntroModal(
                                context,
                                planet: planet,
                                isFirstVisit: false,
                              ),
                            ),
                          ),
                        // Current level badge (1291:5700)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 132,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13.2,
                                vertical: 5.28,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.brandCyan,
                                borderRadius: BorderRadius.circular(15.84),
                                border: Border.all(
                                  color: AppColors.inkNavy,
                                  width: 2.64,
                                ),
                              ),
                              child: Text(
                                planet.currentLevelLabel,
                                style: AppTypography.badgeLabel(
                                  color: AppColors.inkNavy,
                                  fontSize: 14.52,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  PlanetLevel _levelAt(List<PlanetLevel> levels, int number) {
    final index = number - 1;
    if (index < levels.length) return levels[index];
    return PlanetLevel(
      number: number,
      title: 'Nivel $number',
      description: 'Explora nuevas palabras.',
      status: LevelStatus.locked,
    );
  }

  int _globalLevelNumber(int levelNumber) {
    final offset = switch (widget.planetId) {
      'familia' => 0,
      'tiempo' => 5,
      'emocion' => 10,
      _ => 0,
    };
    return offset + levelNumber;
  }

  void _showLevelSheet(
    BuildContext context,
    PlanetLevel level, {
    required bool isReview,
  }) {
    final isLocked = level.status == LevelStatus.locked;
    // Review only replays levels the team already finished.
    final canReview = level.status == LevelStatus.completed;
    final globalLevel = _globalLevelNumber(level.number);
    final rewards = AvatarCatalog.rewardsUnlockedAtLevel(globalLevel);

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
                isReview && !canReview
                    ? 'Completa este nivel en modo Enseñanza para poder repasarlo.'
                    : isLocked
                        ? 'Completa el nivel anterior para desbloquear esta misión.'
                        : level.description,
                textAlign: TextAlign.center,
                style: AppTypography.bodySubtitle(),
              ),
              if (rewards.isNotEmpty) ...[
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        size: 16,
                        color: AppColors.brandYellow,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          level.status == LevelStatus.completed
                              ? 'Regalos desbloqueados'
                              : 'Regalos al completar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySubtitle(
                            color: AppColors.brandYellow,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 84,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: rewards.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, idx) {
                      final reward = rewards[idx];
                      return _RewardPreviewChip(reward: reward);
                    },
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (isReview)
                PuenteButton(
                  label: canReview
                      ? 'Comenzar repaso'
                      : 'Completa este nivel primero',
                  onPressed: canReview
                      ? () {
                          Navigator.of(context).pop();
                          context.push('/review/${widget.planetId}/${level.number}');
                        }
                      : null,
                )
              else
                PuenteButton(
                  label: isLocked ? 'Bloqueado' : 'Comenzar nivel',
                  onPressed: isLocked
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          context.push('/teach/${widget.planetId}/${level.number}');
                        },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RewardPreviewChip extends StatelessWidget {
  const _RewardPreviewChip({required this.reward});

  final AvatarItemSpec reward;

  @override
  Widget build(BuildContext context) {
    Widget preview = Image.asset(
      reward.assetPath,
      fit: BoxFit.contain,
    );

    if (reward.slot == AvatarSlot.hair || reward.slot == AvatarSlot.backHair) {
      final hairColor = CharacterHairPalette.colorAt(
        reward.genderStyle == AvatarGenderStyle.male ? 1 : 0,
      );
      preview = ColorFiltered(
        colorFilter: buildHairColorFilter(
          targetColor: hairColor,
          isBackHair: reward.slot == AvatarSlot.backHair,
          assetIndex: reward.index,
        ),
        child: preview,
      );
      if (reward.accessoryOverlayPath != null) {
        preview = Stack(
          fit: StackFit.expand,
          children: [
            preview,
            Image.asset(reward.accessoryOverlayPath!, fit: BoxFit.contain),
          ],
        );
      }
    }

    return Container(
      width: 78,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.inkNavy.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderNight, width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: preview),
          const SizedBox(height: 4),
          Text(
            reward.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.bodySubtitle(
              color: AppColors.textLight,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Level node from the design (`btn 1`, `btn 2`, `btn`, `Group 360`).
/// Locked nodes use the exported SVG; completed/current nodes are drawn so
/// the level number stays dynamic.
class _LevelNodeButton extends StatelessWidget {
  const _LevelNodeButton({
    required this.size,
    required this.level,
    required this.onTap,
  });

  final double size;
  final PlanetLevel level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Shadow offset from the SVG drop-shadow filter (6.45 on an 80px node).
    final shadowDy = size * 6.45161 / 80;

    final Widget node;
    if (level.status == LevelStatus.locked) {
      node = Stack(
        clipBehavior: Clip.none,
        children: [
          // flutter_svg ignores SVG filters, so the drop shadow is drawn here.
          Positioned(
            left: 0,
            top: shadowDy,
            child: Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                color: AppColors.shadowNight,
                shape: BoxShape.circle,
              ),
            ),
          ),
          SvgPicture.asset(
            'assets/images/planets/level_node_locked.svg',
            width: size,
            height: size + shadowDy,
          ),
        ],
      );
    } else {
      final completed = level.status == LevelStatus.completed;
      node = CustomPaint(
        size: Size(size, size + shadowDy),
        painter: _LevelNodePainter(
          fill: completed ? AppColors.brandYellow : AppColors.brandPink,
          stroke: completed
              ? const Color(0xFFFDE7B7)
              : const Color(0xFFFFB5D0),
          shine: completed
              ? const Color(0xFFFDE7B7)
              : const Color(0xFFFB99BD),
          shadow: completed
              ? const Color(0xFFA06D00)
              : const Color(0xFF880032),
          shadowDy: shadowDy,
        ),
        child: SizedBox(
          width: size,
          height: size + shadowDy,
          child: Padding(
            padding: EdgeInsets.only(bottom: shadowDy),
            child: Center(
              child: Text(
                '${level.number}',
                style: AppTypography.displayHero(
                  fontSize: size * 0.56,
                ).copyWith(color: AppColors.surfaceWhite, height: 1),
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.buttonTap();
        onTap();
      },
      child: SizedBox(width: size, height: size + shadowDy, child: node),
    );
  }
}

class _LevelNodePainter extends CustomPainter {
  const _LevelNodePainter({
    required this.fill,
    required this.stroke,
    required this.shine,
    required this.shadow,
    required this.shadowDy,
  });

  final Color fill;
  final Color stroke;
  final Color shine;
  final Color shadow;
  final double shadowDy;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    final k = d / 80; // SVG geometry is authored on an 80px node.
    final center = Offset(d / 2, d / 2);
    final strokeWidth = 3.87097 * k;
    final radius = 38.0645 * k;

    canvas.drawCircle(
      center.translate(0, shadowDy),
      radius + strokeWidth / 2,
      Paint()..color = shadow,
    );
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    final shinePath = Path()
      ..moveTo(20.5677 * k, 19.092 * k)
      ..cubicTo(
        18.3939 * k,
        20.0646 * k,
        13.9315 * k,
        23.5437 * k,
        13.4723 * k,
        29.6792 * k,
      );
    canvas.drawPath(
      shinePath,
      Paint()
        ..color = shine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.47945 * k
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LevelNodePainter old) =>
      old.fill != fill ||
      old.stroke != stroke ||
      old.shine != shine ||
      old.shadow != shadow ||
      old.shadowDy != shadowDy;
}
