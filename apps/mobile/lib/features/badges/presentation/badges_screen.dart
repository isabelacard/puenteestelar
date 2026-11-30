import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../domain/badge_model.dart';
import '../providers/badges_provider.dart';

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
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                badge.assetPath,
                width: 96,
                height: 102,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 14),
              Text(
                badge.title,
                textAlign: TextAlign.center,
                style: AppTypography.headingMedium(),
              ),
              const SizedBox(height: 6),
              Text(
                badge.description,
                textAlign: TextAlign.center,
                style: AppTypography.bodySubtitle(fontSize: 14),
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
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 40,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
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
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.buttonLabel(fontSize: 14),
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
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 95 / 101,
            child: Image.asset(
              badge.assetPath,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 8),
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
            ),
          ),
        ],
      ),
    );
  }
}
