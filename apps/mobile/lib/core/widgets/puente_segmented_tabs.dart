import 'package:flutter/material.dart';

import '../haptics/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Segmented tabs ("Crear cuenta" / "Iniciar sesión") inside the Auth white card.
class PuenteSegmentedTabs extends StatelessWidget {
  const PuenteSegmentedTabs({
    super.key,
    required this.isSignUp,
    required this.onChanged,
  });

  final bool isSignUp;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.lavenderTrack,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.inkNavy, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabPill(
              label: 'Crear cuenta',
              active: isSignUp,
              onTap: () => onChanged(true),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _TabPill(
              label: 'Iniciar sesión',
              active: !isSignUp,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.buttonTap();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        decoration: active
            ? BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.inkNavy, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.inkNavy,
                    offset: Offset(0, 2),
                    blurRadius: 0,
                  ),
                ],
              )
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyBold(
            color: active ? AppColors.inkNavy : AppColors.textSoft,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
