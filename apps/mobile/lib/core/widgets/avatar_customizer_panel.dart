import 'package:flutter/material.dart';

import '../../features/characters/domain/character_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'alien_avatar.dart';

/// Shared character customization panel matching Figma `custom ok` (`1464:8760`):
/// 6 horizontal scrollable tabs (Flequillo, Cabello, Color pelo, Piel, Ropa, Ojos)
/// + grid of selectable tactile option tiles (including "Ninguno" for hair & outfit).
class AvatarCustomizerPanel extends StatelessWidget {
  const AvatarCustomizerPanel({
    super.key,
    required this.profile,
    required this.onSelectCategory,
    required this.onSelectOption,
  });

  final CharacterProfile profile;
  final ValueChanged<int> onSelectCategory;
  final void Function(int category, int optionIndex) onSelectOption;

  static const _categories = <_CategoryTab>[
    _CategoryTab(label: 'Flequillo', icon: Icons.face_retouching_natural_rounded),
    _CategoryTab(label: 'Cabello', icon: Icons.auto_awesome_rounded),
    _CategoryTab(label: 'Color pelo', icon: Icons.brush_rounded),
    _CategoryTab(label: 'Piel', icon: Icons.palette_outlined),
    _CategoryTab(label: 'Ropa', icon: Icons.checkroom_rounded),
    _CategoryTab(label: 'Ojos', icon: Icons.remove_red_eye_outlined),
  ];

  int _selectedOptionForCategory(int category) {
    return switch (category) {
      0 => profile.selectedHairIndex,
      1 => profile.selectedBackHairIndex,
      2 => profile.selectedHairColorIndex,
      3 => profile.selectedColorIndex,
      4 => profile.selectedOutfitIndex,
      _ => profile.selectedEyesIndex,
    };
  }

  @override
  Widget build(BuildContext context) {
    final activeCategory =
        profile.selectedCategoryIndex.clamp(0, _categories.length - 1);
    final activeOption = _selectedOptionForCategory(activeCategory);

    final isHairColorTab = activeCategory == 2;
    final isSkinColorTab = activeCategory == 3;
    final isColorTab = isHairColorTab || isSkinColorTab;
    final hasNoneOption =
        activeCategory == 0 || activeCategory == 1 || activeCategory == 4;

    final itemCount = isHairColorTab
        ? CharacterHairPalette.colors.length
        : isSkinColorTab
            ? CharacterSkinPalette.colors.length
            : hasNoneOption
                ? 7
                : 6;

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
                  onTap: () => onSelectCategory(index),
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
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, gridIndex) {
            final optionValue =
                hasNoneOption ? gridIndex - 1 : gridIndex;
            final selected = optionValue == activeOption;
            final tileColor = isHairColorTab
                ? CharacterHairPalette.colorAt(optionValue)
                : isSkinColorTab
                    ? CharacterSkinPalette.colorAt(optionValue)
                    : AppColors.surfaceNight;

            return GestureDetector(
              onTap: () => onSelectOption(activeCategory, optionValue),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: double.infinity,
                    height: double.infinity,
                    padding: isColorTab
                        ? EdgeInsets.zero
                        : const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tileColor,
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
                    child: isColorTab
                        ? const SizedBox.expand()
                        : _buildOptionContent(
                            activeCategory,
                            optionValue,
                            selected: selected,
                          ),
                  ),
                  if (selected)
                    Positioned(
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
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildOptionContent(
    int category,
    int optionValue, {
    required bool selected,
  }) {
    if (optionValue < 0) {
      return Column(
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
              color: selected ? AppColors.surfaceWhite : AppColors.textLight,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    final assetPath = switch (category) {
      0 => 'assets/images/characters/hair_${optionValue + 1}.png',
      1 => 'assets/images/characters/back_hair_${optionValue + 1}.png',
      4 => 'assets/images/characters/outfit_${optionValue + 1}.png',
      _ => 'assets/images/characters/eyes_${optionValue + 1}.png',
    };

    final image = Image.asset(
      assetPath,
      fit: BoxFit.contain,
    );

    if (category == 0 || category == 1) {
      final hairColor =
          CharacterHairPalette.colorAt(profile.selectedHairColorIndex);
      return ColorFiltered(
        colorFilter: buildHairColorFilter(
          targetColor: hairColor,
          isBackHair: category == 1,
          assetIndex: optionValue,
        ),
        child: image,
      );
    }

    return image;
  }
}

class _CategoryTab {
  const _CategoryTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
