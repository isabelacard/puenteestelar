import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../domain/badge_model.dart';
import '../providers/badges_provider.dart';

const ColorFilter _lockedBadgeFilter = ColorFilter.matrix(<double>[
  0.22, 0.50, 0.12, 0, 18,
  0.22, 0.50, 0.12, 0, 16,
  0.28, 0.58, 0.22, 0, 56,
  0, 0, 0, 1, 0,
]);

/// Screen 10 — Stellar Badges (`Insignias`, node 1411:13968).
class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(badgesProvider);
    final badges = state.filteredBadges;

    return CosmicScaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Insignias Estelares',
                style: AppTypography.displayHero(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                'Colecciona insignias por cada logro alcanzado.',
                style: AppTypography.bodySubtitle(fontSize: 14.5),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _FilterChip(
                      label: 'Todas',
                      selected: state.filter == BadgeFilter.all,
                      onTap: () => ref
                          .read(badgesProvider.notifier)
                          .setFilter(BadgeFilter.all),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FilterChip(
                      label: 'Obtenidas',
                      selected: state.filter == BadgeFilter.earned,
                      onTap: () => ref
                          .read(badgesProvider.notifier)
                          .setFilter(BadgeFilter.earned),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FilterChip(
                      label: 'Bloqueadas',
                      selected: state.filter == BadgeFilter.locked,
                      onTap: () => ref
                          .read(badgesProvider.notifier)
                          .setFilter(BadgeFilter.locked),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              if (badges.isEmpty)
                _EmptyBadgesCard(filter: state.filter)
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: badges.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.72,
                  ),
                  itemBuilder: (context, index) {
                    final badge = badges[index];
                    return _BadgeGridItem(
                      badge: badge,
                      onTap: () => _showBadgeDetail(context, badge),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBadgeDetail(BuildContext context, StarBadge badge) {
    final progressRatio = badge.target == 0
        ? 0.0
        : (badge.progress / badge.target).clamp(0.0, 1.0);

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surfaceNight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: badge.earned ? AppColors.brandCyan : AppColors.borderNight,
            width: 2,
          ),
        ),
        // Scrolls instead of overflowing when the description is long on
        // short screens.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BadgeArtwork(
                assetPath: badge.assetPath,
                earned: badge.earned,
                width: 96,
                height: 102,
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.brandPurple.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.lavenderTrack.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  badge.category,
                  style: AppTypography.caption(
                    color: AppColors.lavenderTrack,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                badge.title,
                textAlign: TextAlign.center,
                style: AppTypography.headingMedium(fontSize: 21),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.nightBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderNight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cómo desbloquear',
                      style: AppTypography.caption(
                        color: AppColors.brandCyan,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      badge.condition,
                      style: AppTypography.bodySubtitle(
                        color: AppColors.surfaceWhite,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Progreso',
                          style: AppTypography.caption(
                            color: AppColors.textLight,
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          '${badge.progress} / ${badge.target} ${badge.progressUnit}',
                          style: AppTypography.caption(
                            color: badge.earned
                                ? AppColors.brandCyan
                                : AppColors.surfaceWhite,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 8,
                        width: double.infinity,
                        color: AppColors.nightDeep,
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progressRatio,
                          child: Container(
                            decoration: BoxDecoration(
                              color: badge.earned
                                  ? AppColors.brandCyan
                                  : AppColors.brandPink,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                badge.description,
                textAlign: TextAlign.center,
                style: AppTypography.bodySubtitle(fontSize: 13.5),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: badge.earned
                      ? AppColors.brandCyan
                      : AppColors.nightBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  badge.earned ? 'Obtenida' : 'Bloqueada',
                  style: AppTypography.badgeLabel(
                    color: badge.earned
                        ? AppColors.inkNavy
                        : AppColors.textLight,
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

class _BadgeArtwork extends StatelessWidget {
  const _BadgeArtwork({
    required this.assetPath,
    required this.earned,
    this.width,
    this.height,
  });

  final String assetPath;
  final bool earned;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: BoxFit.contain,
    );

    if (earned) return image;

    return ColorFiltered(
      colorFilter: _lockedBadgeFilter,
      child: Opacity(
        opacity: 0.78,
        child: image,
      ),
    );
  }
}

class _EmptyBadgesCard extends StatelessWidget {
  const _EmptyBadgesCard({required this.filter});

  final BadgeFilter filter;

  @override
  Widget build(BuildContext context) {
    final isEarnedFilter = filter == BadgeFilter.earned;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surfaceNight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderNight, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowNight,
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            isEarnedFilter
                ? Icons.emoji_events_outlined
                : Icons.auto_awesome_rounded,
            color: AppColors.brandCyan,
            size: 44,
          ),
          const SizedBox(height: 12),
          Text(
            isEarnedFilter
                ? 'Aún no tienes insignias obtenidas'
                : '¡Completaste todas las insignias!',
            textAlign: TextAlign.center,
            style: AppTypography.headingMedium(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            isEarnedFilter
                ? 'Explora Planeta Familia y completa tu primer nivel para desbloquear Primer contacto.'
                : 'Has conquistado cada desafío estelar en equipo.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySubtitle(fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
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
        height: 40,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandPink : AppColors.surfaceNight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.lavenderBg : AppColors.borderNight,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? AppColors.brandPinkShadow
                  : AppColors.shadowNight,
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        // Shrinks the label instead of cutting it ("Bloquea…") on narrow phones.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: AppTypography.buttonLabel(fontSize: 14),
          ),
        ),
      ),
    );
  }
}

class _BadgeGridItem extends StatelessWidget {
  const _BadgeGridItem({
    required this.badge,
    required this.onTap,
  });

  final StarBadge badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.buttonTap();
        onTap();
      },
      // Artwork absorbs whatever height is left after the 2-line title, so the
      // cell never overflows on narrow phones (Galaxy S9: 94dp-wide cells).
      child: Column(
        children: [
          Expanded(
            child: _BadgeArtwork(
              assetPath: badge.assetPath,
              earned: badge.earned,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            badge.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.caption(
              color: badge.earned
                  ? AppColors.surfaceWhite
                  : AppColors.textLight,
              fontSize: 12,
            ).copyWith(height: 1.2),
          ),
        ],
      ),
    );
  }
}
