import 'package:flutter/material.dart';

import '../haptics/app_haptics.dart';
import '../theme/app_colors.dart';

/// Floating cosmic bottom navigation bar with 4 tabs (Home, Badges, Customize, Profile).
class PuenteNavBar extends StatelessWidget {
  const PuenteNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _icons = <IconData>[
    Icons.home_outlined,
    Icons.emoji_events_outlined,
    Icons.palette_outlined,
    Icons.person_outline_rounded,
  ];

  static const _activeIcons = <IconData>[
    Icons.home_rounded,
    Icons.emoji_events_rounded,
    Icons.palette_rounded,
    Icons.person_rounded,
  ];

  static const _labels = <String>[
    'Inicio',
    'Insignias',
    'Personaje',
    'Perfil',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
        child: Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceNight,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.borderNight, width: 2),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowNight,
                offset: Offset(0, 5),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            children: List.generate(_icons.length, (index) {
              final selected = index == currentIndex;
              return Expanded(
                child: Semantics(
                  label: _labels[index],
                  selected: selected,
                  button: true,
                  child: GestureDetector(
                    onTap: () {
                      AppHaptics.buttonTap();
                      onTap(index);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 54,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: selected
                          ? BoxDecoration(
                              color: AppColors.brandPink,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.brandPinkShadow,
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            )
                          : null,
                      child: Icon(
                        selected ? _activeIcons[index] : _icons[index],
                        color: selected
                            ? AppColors.surfaceWhite
                            : AppColors.textLight.withValues(alpha: 0.65),
                        size: 26,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
