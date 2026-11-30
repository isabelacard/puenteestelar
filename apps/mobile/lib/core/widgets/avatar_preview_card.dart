import 'package:flutter/material.dart';

import '../../features/characters/domain/character_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'alien_avatar.dart';

/// Character preview card with yellow (Caregiver) or cyan (Child) 3D border
/// and overlapping top badge rendering the live layered [AlienAvatar].
class AvatarPreviewCard extends StatelessWidget {
  const AvatarPreviewCard({
    super.key,
    required this.profile,
    this.badgeLabel,
    this.width = 224,
    this.height = 200,
    this.showEditBadge = false,
    this.onTap,
  });

  final CharacterProfile profile;
  final String? badgeLabel;
  final double width;
  final double height;
  final bool showEditBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isCaregiver = profile.role == CharacterRole.caregiver;
    final borderColor =
        isCaregiver ? AppColors.brandYellow : AppColors.brandCyan;
    final shadowColor =
        isCaregiver ? AppColors.brandYellowShadow : AppColors.brandCyanShadow;
    final pillText = badgeLabel ?? (isCaregiver ? 'Cuidador' : 'Niño');

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height + 20,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 16,
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: AppColors.surfaceNight,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: borderColor, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      offset: const Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                padding: EdgeInsets.fromLTRB(
                  width * 0.1,
                  height * 0.12,
                  width * 0.1,
                  height * 0.08,
                ),
                child: AlienAvatar(profile: profile),
              ),
            ),
            // Top overlapping role/name badge
            Positioned(
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  pillText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.badgeLabel(
                    color: AppColors.inkNavy,
                    fontSize: width < 180 ? 12 : 14,
                  ),
                ),
              ),
            ),
            if (showEditBadge)
              Positioned(
                right: -4,
                bottom: -2,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceNight,
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.shadowNight,
                        offset: Offset(0, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.surfaceWhite,
                    size: 18,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
