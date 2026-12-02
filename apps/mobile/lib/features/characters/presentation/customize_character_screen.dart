import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/alien_avatar.dart';
import '../../../core/widgets/avatar_customizer_panel.dart';
import '../../../core/widgets/avatar_preview_card.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../auth/providers/auth_provider.dart';
import '../../progress/providers/progress_provider.dart';
import '../domain/character_model.dart';
import '../providers/team_provider.dart';

class ActiveCustomizeRoleNotifier extends Notifier<CharacterRole> {
  @override
  CharacterRole build() => CharacterRole.caregiver;

  void setRole(CharacterRole role) {
    state = role;
  }
}

final activeCustomizeRoleProvider =
    NotifierProvider<ActiveCustomizeRoleNotifier, CharacterRole>(
  ActiveCustomizeRoleNotifier.new,
);

/// Screens 11 & 12 — Customize Character (`Edit character daniel` 1401:12500 & `Edit character molly` 1401:12054).
class CustomizeCharacterScreen extends ConsumerWidget {
  const CustomizeCharacterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeRole = ref.watch(activeCustomizeRoleProvider);
    final team = ref.watch(teamProvider);
    final unlockedLevels =
        ref.watch(progressProvider).stats.totalCompletedLevels;
    final activeProfile = team.byRole(activeRole);

    return CosmicScaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 128),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Personalizar\nPersonaje',
                textAlign: TextAlign.center,
                style: AppTypography.displayHero(fontSize: 32),
              ),
              const SizedBox(height: 18),
              // Character switcher pills (Molly / Daniel)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _CharacterSwitchPill(
                    profile: team.caregiver,
                    activeColor: AppColors.brandYellow,
                    activeShadow: AppColors.brandYellowShadow,
                    inactiveColor: const Color(0xFF9C7B37),
                    active: activeRole == CharacterRole.caregiver,
                    onTap: () => ref
                        .read(activeCustomizeRoleProvider.notifier)
                        .setRole(CharacterRole.caregiver),
                  ),
                  const SizedBox(width: 12),
                  _CharacterSwitchPill(
                    profile: team.child,
                    activeColor: AppColors.brandCyan,
                    activeShadow: AppColors.brandCyanShadow,
                    inactiveColor: const Color(0xFF287D9C),
                    active: activeRole == CharacterRole.child,
                    onTap: () => ref
                        .read(activeCustomizeRoleProvider.notifier)
                        .setRole(CharacterRole.child),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              AvatarPreviewCard(profile: activeProfile),
              const SizedBox(height: 24),
              AvatarCustomizerPanel(
                profile: activeProfile,
                unlockedLevels: unlockedLevels,
                onSelectCategory: (cat) => ref
                    .read(teamProvider.notifier)
                    .selectCategory(activeRole, cat),
                onSelectOption: (cat, opt) {
                  ref
                      .read(teamProvider.notifier)
                      .selectOption(activeRole, cat, opt);
                  ref.read(authProvider.notifier).syncTeamSilently();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CharacterSwitchPill extends StatelessWidget {
  const _CharacterSwitchPill({
    required this.profile,
    required this.activeColor,
    required this.activeShadow,
    required this.inactiveColor,
    required this.active,
    required this.onTap,
  });

  final CharacterProfile profile;
  final Color activeColor;
  final Color activeShadow;
  final Color inactiveColor;
  final bool active;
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
        height: 52,
        constraints: const BoxConstraints(minWidth: 118, maxWidth: 160),
        padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
        decoration: BoxDecoration(
          color: active ? activeColor : inactiveColor.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: active
                  ? activeShadow
                  : AppColors.shadowNight.withValues(alpha: 0.6),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceWhite,
                border: Border.all(color: AppColors.inkNavy, width: 1.5),
              ),
              child: ClipOval(
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: AlienAvatar(profile: profile, headOnly: true),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.buttonLabel(
                  color: AppColors.inkNavy,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
