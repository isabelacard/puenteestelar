import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/alien_avatar.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../badges/providers/badges_provider.dart';
import '../../characters/domain/character_model.dart';
import '../../characters/providers/team_provider.dart';
import '../../home/providers/home_provider.dart';
import 'invite_friend_sheet.dart';

/// Screen 13 — Profile (`Perfil`, node 1402:4257).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(teamProvider);
    final home = ref.watch(homeProvider);
    final earnedBadges = ref.watch(badgesProvider).earnedBadges.take(6).toList();

    return CosmicScaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nuestro equipo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySubtitle(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${team.caregiver.name} y ${team.child.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headingLarge(fontSize: 26),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PuenteIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Editar Perfil',
                    onPressed: () => context.push('/profile/edit'),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Overlapping circular dual avatars
              Center(
                child: SizedBox(
                  width: 152,
                  height: 94,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 0,
                        child: _CircleTeamAvatar(
                          profile: team.child,
                          size: 84,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: _CircleTeamAvatar(
                          profile: team.caregiver,
                          size: 90,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Weekly streak card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: BoxDecoration(
                  color: AppColors.brandPurple,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadowNight,
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Racha de la semana',
                      style: AppTypography.headingMedium(fontSize: 17),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: home.weeklyStreak.map((day) {
                        return Expanded(
                          child: Column(
                            children: [
                              Text(
                                day.label,
                                style: AppTypography.caption(
                                  color: AppColors.surfaceWhite,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _StreakDayCircle(status: day.status),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Invite another family card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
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
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.brandCyan,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.inkNavy, width: 2),
                      ),
                      child: const Icon(
                        Icons.card_giftcard_rounded,
                        color: AppColors.inkNavy,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Invita a otra familia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.headingMedium(fontSize: 16.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Comparte Puente Estelar por correo',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySubtitle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        AppHaptics.buttonTap();
                        showInviteFriendSheet(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandPink,
                        foregroundColor: AppColors.surfaceWhite,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Invitar',
                        style: AppTypography.buttonLabel(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // My Badges section
              Text(
                'Mis Insignias',
                style: AppTypography.headingMedium(fontSize: 20),
              ),
              const SizedBox(height: 16),
              if (earnedBadges.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 22,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceNight,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.borderNight,
                      width: 2,
                    ),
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
                      const Icon(
                        Icons.emoji_events_outlined,
                        color: AppColors.brandCyan,
                        size: 38,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Aún no has desbloqueado insignias',
                        textAlign: TextAlign.center,
                        style: AppTypography.headingMedium(fontSize: 16.5),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Completa tu primer nivel en Planeta Familia para ganar Primer contacto.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySubtitle(fontSize: 13.5),
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: () {
                          AppHaptics.buttonTap();
                          context.go('/badges');
                        },
                        child: Text(
                          'Ver todas las insignias',
                          style: AppTypography.buttonLabel(
                            color: AppColors.brandCyan,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: earnedBadges.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.74,
                  ),
                  itemBuilder: (context, index) {
                    final badge = earnedBadges[index];
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AspectRatio(
                          aspectRatio: 95 / 101,
                          child: Image.asset(
                            badge.assetPath,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          badge.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption(
                            color: AppColors.surfaceWhite,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleTeamAvatar extends StatelessWidget {
  const _CircleTeamAvatar({
    required this.profile,
    required this.size,
  });

  final CharacterProfile profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.inkNavy, width: 2.5),
      ),
      child: ClipOval(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AlienAvatar(profile: profile, headOnly: true),
        ),
      ),
    );
  }
}

class _StreakDayCircle extends StatelessWidget {
  const _StreakDayCircle({required this.status});

  final DayStreakStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      DayStreakStatus.done => Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.brandPink,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.inkNavy, width: 2),
          ),
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.surfaceWhite,
            size: 20,
          ),
        ),
      DayStreakStatus.todayFlame => Container(
          width: 36,
          height: 36,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.brandPink,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.inkNavy, width: 2),
          ),
          child: Image.asset(
            'assets/images/streak_flame.png',
            fit: BoxFit.contain,
          ),
        ),
      DayStreakStatus.pending => Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.borderNight,
              width: 2.5,
            ),
          ),
        ),
    };
  }
}
