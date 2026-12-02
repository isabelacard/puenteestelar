import 'package:flutter/material.dart';

import '../../features/characters/domain/avatar_catalog.dart';
import '../../features/characters/domain/character_model.dart';
import '../haptics/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'alien_avatar.dart';

/// Shared character customization panel with 10 horizontal scrollable tabs
/// (Flequillo, Cabello, Color pelo, Piel, Ojos, Bocas, Superior, Inferior,
/// Calzado, Extras) split into base styles and level-unlocked gift rewards.
class AvatarCustomizerPanel extends StatelessWidget {
  const AvatarCustomizerPanel({
    super.key,
    required this.profile,
    required this.onSelectCategory,
    required this.onSelectOption,
    this.unlockedLevels = 0,
  });

  final CharacterProfile profile;
  final ValueChanged<int> onSelectCategory;
  final void Function(int category, int optionIndex) onSelectOption;
  final int unlockedLevels;

  static const _categories = <_CategoryTab>[
    _CategoryTab(label: 'Flequillo', icon: Icons.face_retouching_natural_rounded),
    _CategoryTab(label: 'Cabello', icon: Icons.auto_awesome_rounded),
    _CategoryTab(label: 'Color pelo', icon: Icons.brush_rounded),
    _CategoryTab(label: 'Piel', icon: Icons.palette_outlined),
    _CategoryTab(label: 'Ojos', icon: Icons.remove_red_eye_outlined),
    _CategoryTab(label: 'Bocas', icon: Icons.sentiment_satisfied_alt_rounded),
    _CategoryTab(label: 'Superior', icon: Icons.checkroom_rounded),
    _CategoryTab(label: 'Inferior', icon: Icons.layers_rounded),
    _CategoryTab(label: 'Calzado', icon: Icons.directions_run_rounded),
    _CategoryTab(label: 'Extras', icon: Icons.stars_rounded),
  ];

  int _selectedOptionForCategory(int category) {
    return switch (category) {
      0 => profile.selectedHairIndex,
      1 => profile.selectedBackHairIndex,
      2 => profile.selectedHairColorIndex,
      3 => profile.selectedColorIndex,
      4 => profile.selectedEyesIndex,
      5 => profile.selectedMouthIndex,
      6 => profile.selectedOutfitIndex,
      7 => profile.selectedBottomIndex,
      8 => profile.selectedShoesIndex,
      _ => profile.selectedAccessoryIndex,
    };
  }

  AvatarSlot? _slotForCategory(int category) {
    return switch (category) {
      0 => AvatarSlot.hair,
      1 => AvatarSlot.backHair,
      4 => AvatarSlot.eyes,
      5 => AvatarSlot.mouth,
      6 => AvatarSlot.top,
      7 => AvatarSlot.bottom,
      8 => AvatarSlot.shoes,
      9 => AvatarSlot.accessory,
      _ => null,
    };
  }

  bool _hasNoneOption(int category) {
    return category == 0 ||
        category == 1 ||
        category == 6 ||
        category == 7 ||
        category == 8 ||
        category == 9;
  }

  @override
  Widget build(BuildContext context) {
    final activeCategory =
        profile.selectedCategoryIndex.clamp(0, _categories.length - 1);
    final activeOption = _selectedOptionForCategory(activeCategory);

    final isHairColorTab = activeCategory == 2;
    final isSkinColorTab = activeCategory == 3;
    final isColorTab = isHairColorTab || isSkinColorTab;
    final showBaldHint = isHairColorTab &&
        profile.selectedHairIndex < 0 &&
        profile.selectedBackHairIndex < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personaliza tu Personaje',
          style: AppTypography.bodySubtitle(
            color: AppColors.surfaceWhite,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final selected = index == activeCategory;
              final tab = _categories[index];
              final contentColor = selected
                  ? AppColors.brandCyan
                  : AppColors.brandPurple.withValues(alpha: 0.9);
              return Tooltip(
                message: tab.label,
                child: GestureDetector(
                  onTap: () {
                    AppHaptics.buttonTap();
                    onSelectCategory(index);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceNight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected
                            ? AppColors.brandCyan
                            : AppColors.borderNight,
                        width: 2.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tab.icon,
                          color: contentColor,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tab.label,
                          style: AppTypography.bodySubtitle(
                            color: selected
                                ? AppColors.surfaceWhite
                                : AppColors.textLight,
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (showBaldHint) ...[
          const SizedBox(height: 12),
          Text(
            'Elige un flequillo o cabello para ver este color',
            style: AppTypography.bodySubtitle(
              color: AppColors.textLight,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (isColorTab)
          _buildColorGrid(
            activeCategory: activeCategory,
            activeOption: activeOption,
            isHairColorTab: isHairColorTab,
          )
        else
          _buildAssetSections(
            context: context,
            activeCategory: activeCategory,
            activeOption: activeOption,
          ),
      ],
    );
  }

  Widget _buildColorGrid({
    required int activeCategory,
    required int activeOption,
    required bool isHairColorTab,
  }) {
    final colors = isHairColorTab
        ? CharacterHairPalette.colors
        : CharacterSkinPalette.colors;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: colors.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final selected = index == activeOption;
        return GestureDetector(
          onTap: () {
            AppHaptics.buttonTap();
            onSelectOption(activeCategory, index);
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: colors[index],
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: selected
                        ? AppColors.brandCyan
                        : AppColors.borderNight,
                    width: selected ? 2.5 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: selected
                          ? AppColors.brandCyanShadow
                          : AppColors.shadowNight,
                      offset: const Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
              ),
              if (selected) _SelectedCheckBadge(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAssetSections({
    required BuildContext context,
    required int activeCategory,
    required int activeOption,
  }) {
    final slot = _slotForCategory(activeCategory);
    if (slot == null) return const SizedBox.shrink();

    final items = AvatarCatalog.itemsForSlot(slot);
    final baseItems = items.where((i) => i.requiredLevels == 0).toList();
    final giftItems = items.where((i) => i.requiredLevels > 0).toList()
      ..sort((a, b) => a.requiredLevels.compareTo(b.requiredLevels));
    final hasNone = _hasNoneOption(activeCategory);
    final unlockedGiftCount =
        giftItems.where((i) => AvatarCatalog.isUnlocked(i, unlockedLevels)).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasNone || baseItems.isNotEmpty) ...[
          _SectionHeader(title: 'Estilos base'),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: (hasNone ? 1 : 0) + baseItems.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, gridIndex) {
              if (hasNone && gridIndex == 0) {
                return _buildNoneTile(
                  activeCategory: activeCategory,
                  selected: activeOption < 0,
                );
              }
              final item = baseItems[hasNone ? gridIndex - 1 : gridIndex];
              return _buildItemTile(
                context: context,
                activeCategory: activeCategory,
                item: item,
                selected: item.index == activeOption,
                isGift: false,
              );
            },
          ),
        ],
        if (giftItems.isNotEmpty) ...[
          if (hasNone || baseItems.isNotEmpty) const SizedBox(height: 18),
          _SectionHeader(
            title: 'Regalos por nivel',
            trailingCount: '$unlockedGiftCount/${giftItems.length}',
            icon: Icons.card_giftcard_rounded,
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: giftItems.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final item = giftItems[index];
              return _buildItemTile(
                context: context,
                activeCategory: activeCategory,
                item: item,
                selected: item.index == activeOption,
                isGift: true,
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildNoneTile({
    required int activeCategory,
    required bool selected,
  }) {
    return GestureDetector(
      onTap: () {
        AppHaptics.buttonTap();
        onSelectOption(activeCategory, -1);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: double.infinity,
            height: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceNight,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected ? AppColors.brandCyan : AppColors.borderNight,
                width: selected ? 2.5 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected
                      ? AppColors.brandCyanShadow
                      : AppColors.shadowNight,
                  offset: const Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.block_rounded,
                  size: 24,
                  color: selected ? AppColors.brandCyan : AppColors.textLight,
                ),
                const SizedBox(height: 4),
                Text(
                  'Ninguno',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySubtitle(
                    color: selected
                        ? AppColors.surfaceWhite
                        : AppColors.textLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (selected) _SelectedCheckBadge(),
        ],
      ),
    );
  }

  Widget _buildItemTile({
    required BuildContext context,
    required int activeCategory,
    required AvatarItemSpec item,
    required bool selected,
    required bool isGift,
  }) {
    final unlocked = AvatarCatalog.isUnlocked(item, unlockedLevels);

    return Tooltip(
      message: unlocked
          ? item.label
          : '${item.label} (Nivel ${item.requiredLevels})',
      child: GestureDetector(
        onTap: () {
          AppHaptics.buttonTap();
          if (unlocked) {
            onSelectOption(activeCategory, item.index);
          } else {
            final unit = item.requiredLevels == 1 ? 'nivel' : 'niveles';
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    'Completa ${item.requiredLevels} $unit para desbloquear "${item.label}"',
                  ),
                ),
              );
          }
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: double.infinity,
              height: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceNight,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected
                      ? AppColors.brandCyan
                      : AppColors.borderNight,
                  width: selected ? 2.5 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: selected
                        ? AppColors.brandCyanShadow
                        : AppColors.shadowNight,
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Opacity(
                opacity: unlocked ? 1.0 : 0.38,
                child: _buildItemImage(item),
              ),
            ),
            if (!unlocked)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.inkNavy.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.inkNavy.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.brandPurple.withValues(alpha: 0.8),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lock_rounded,
                              size: 11,
                              color: AppColors.brandYellow,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Nv. ${item.requiredLevels}',
                              style: AppTypography.bodySubtitle(
                                color: AppColors.surfaceWhite,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (isGift && unlocked)
              Positioned(
                top: -4,
                left: -4,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppColors.brandYellow,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.inkNavy,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: AppColors.inkNavy,
                    size: 11,
                  ),
                ),
              ),
            if (selected && unlocked) _SelectedCheckBadge(),
          ],
        ),
      ),
    );
  }

  Widget _buildItemImage(AvatarItemSpec item) {
    final baseImage = Image.asset(
      item.assetPath,
      fit: BoxFit.contain,
    );

    if (item.slot == AvatarSlot.hair || item.slot == AvatarSlot.backHair) {
      final hairColor =
          CharacterHairPalette.colorAt(profile.selectedHairColorIndex);
      final tinted = ColorFiltered(
        colorFilter: buildHairColorFilter(
          targetColor: hairColor,
          isBackHair: item.slot == AvatarSlot.backHair,
          assetIndex: item.index,
        ),
        child: baseImage,
      );
      if (item.accessoryOverlayPath != null) {
        return Stack(
          fit: StackFit.expand,
          children: [
            tinted,
            Image.asset(
              item.accessoryOverlayPath!,
              fit: BoxFit.contain,
            ),
          ],
        );
      }
      return tinted;
    }

    return baseImage;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.trailingCount,
    this.icon,
  });

  final String title;
  final String? trailingCount;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: AppColors.brandYellow),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySubtitle(
              color: AppColors.textLight,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailingCount != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surfaceNight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderNight, width: 1.5),
            ),
            child: Text(
              trailingCount!,
              style: AppTypography.bodySubtitle(
                color: AppColors.brandYellow,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _SelectedCheckBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -5,
      right: -4,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: AppColors.brandCyan,
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.inkNavy,
            width: 1.5,
          ),
        ),
        child: const Icon(
          Icons.check_rounded,
          color: AppColors.inkNavy,
          size: 14,
        ),
      ),
    );
  }
}

class _CategoryTab {
  const _CategoryTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
