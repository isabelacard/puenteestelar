import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/haptics/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/alien_avatar.dart';
import '../../../../core/widgets/puente_button.dart';
import '../../../badges/providers/badges_provider.dart';
import '../../../characters/domain/character_model.dart';
import '../../../progress/data/progress_repository.dart';
import '../../domain/word_catalog.dart';
import 'sign_video_card.dart';

/// Shared pill button matching `Lento`, `Repetir`, `Validar`, `Comprobar` in Figma.
class TeachingActionPill extends StatelessWidget {
  const TeachingActionPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.backgroundColor = AppColors.surfaceWhite,
    this.foregroundColor = AppColors.inkNavy,
    this.borderColor = AppColors.inkNavy,
    this.shadowColor = AppColors.inkNavy,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final Color shadowColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.buttonTap();
              onTap!();
            },
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 2.3),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.badgeLabel(
                color: foregroundColor,
                fontSize: 13.5,
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 6),
              Icon(icon, color: foregroundColor, size: 16),
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated 8-spoke spinner matching `Esperando validación...` (`Cuidador 5` / `Niño 5`).
class PinkValidationSpinner extends StatefulWidget {
  const PinkValidationSpinner({super.key});

  @override
  State<PinkValidationSpinner> createState() => _PinkValidationSpinnerState();
}

class _PinkValidationSpinnerState extends State<PinkValidationSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Container(
        width: 72,
        height: 72,
        decoration: const BoxDecoration(
          color: AppColors.spinnerPink,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.inkNavy,
              offset: Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: CustomPaint(
          painter: _SpinnerSpokesPainter(),
        ),
      ),
    );
  }
}

class _SpinnerSpokesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = AppColors.surfaceWhite
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi) / 4;
      final p1 = Offset(
        center.dx + math.cos(angle) * 11,
        center.dy + math.sin(angle) * 11,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * 21,
        center.dy + math.sin(angle) * 21,
      );
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Modal card for `Error` (`1331:5439`) and `Acierto` (`1340:5635`) and `Cuidador 6` (`1351:6667`).
class TeachingFeedbackModal extends StatelessWidget {
  const TeachingFeedbackModal({
    super.key,
    required this.isError,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onContinue,
  });

  final bool isError;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final circleColor = isError ? AppColors.brandPink : AppColors.brandGreen;
    final buttonBg = isError ? AppColors.brandPink : AppColors.brandGreen;
    final buttonShadow =
        isError ? AppColors.brandPinkShadow : AppColors.brandGreenShadow;

    return ModalBackdrop(
      child: Container(
        width: 344,
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.inkNavy, width: 3.5),
          boxShadow: const [
            BoxShadow(
              color: AppColors.inkNavy,
              offset: Offset(0, 6),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: circleColor,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.inkNavy,
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Icon(
                isError ? Icons.close_rounded : Icons.check_rounded,
                color: AppColors.surfaceWhite,
                size: 42,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.headingLarge(
                color: AppColors.inkNavy,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTypography.bodySubtitle(
                color: AppColors.textSoft,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            PuenteButton(
              label: buttonLabel,
              height: 48,
              backgroundColor: buttonBg,
              shadowColor: buttonShadow,
              onPressed: onContinue,
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal `Niño 1` (`1351:9146`) — handoff card before child spells.
class ChildTurnHandoffCard extends StatelessWidget {
  const ChildTurnHandoffCard({
    super.key,
    required this.childProfile,
    required this.onStart,
  });

  final CharacterProfile childProfile;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 344,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.brandPurple, width: 3),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cyanDeepAccent,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.brandCyan,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.cyanDeepAccent, width: 3),
            ),
            padding: const EdgeInsets.all(6),
            child: ClipOval(
              child: AlienAvatar(
                profile: childProfile,
                headOnly: true,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '¡Turno de ${childProfile.name}!',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.headingLarge(
              color: AppColors.inkNavy,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Prepara al niño para su lección.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySubtitle(
              color: AppColors.textSoft,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          TeachingActionPill(
            label: 'Comenzar',
            icon: Icons.arrow_forward_rounded,
            backgroundColor: AppColors.brandCyan,
            foregroundColor: AppColors.inkNavy,
            borderColor: AppColors.inkNavy,
            shadowColor: AppColors.cyanDeepAccent,
            onTap: onStart,
          ),
        ],
      ),
    );
  }
}

/// Modal `Niño 5` (`1359:10125`) — white validation waiting card with quick fallback triggers.
class WhiteboardWaitingModal extends StatelessWidget {
  const WhiteboardWaitingModal({
    super.key,
    required this.onApproveFallback,
    required this.onRejectFallback,
  });

  final VoidCallback onApproveFallback;
  final VoidCallback onRejectFallback;

  @override
  Widget build(BuildContext context) {
    return ModalBackdrop(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 344,
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.inkNavy, width: 3.5),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.inkNavy,
                  offset: Offset(0, 6),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PinkValidationSpinner(),
                const SizedBox(height: 14),
                Text(
                  'Esperando validación...',
                  textAlign: TextAlign.center,
                  style: AppTypography.headingLarge(
                    color: AppColors.inkNavy,
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Presiona el botón verde para aprobar o el botón rojo para reprobar.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySubtitle(
                    color: AppColors.textSoft,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TeachingActionPill(
                      label: 'Reprobar',
                      icon: Icons.close_rounded,
                      backgroundColor: AppColors.brandPink,
                      foregroundColor: AppColors.surfaceWhite,
                      borderColor: AppColors.inkNavy,
                      shadowColor: AppColors.brandPinkShadow,
                      onTap: onRejectFallback,
                    ),
                    const SizedBox(width: 10),
                    TeachingActionPill(
                      label: 'Aprobar',
                      icon: Icons.check_rounded,
                      backgroundColor: AppColors.brandGreen,
                      foregroundColor: AppColors.surfaceWhite,
                      borderColor: AppColors.inkNavy,
                      shadowColor: AppColors.brandGreenShadow,
                      onTap: onApproveFallback,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.brandCyan,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.inkNavy, width: 2.3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Validando',
                  style: AppTypography.badgeLabel(
                    color: AppColors.inkNavy,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_rounded,
                  color: AppColors.inkNavy,
                  size: 16,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Modal `Niño 3` (`1351:9773`) and `Niño 6` (`1399:11431`) — LSC video celebration overlay.
class LscCelebrationModal extends StatelessWidget {
  const LscCelebrationModal({
    super.key,
    required this.word,
    required this.buttonLabel,
    required this.onContinue,
  });

  final WordEntry word;
  final String buttonLabel;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return ModalBackdrop(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SignVideoCard(
            word: word,
            width: 312,
            height: 222,
            isCelebration: true,
          ),
          const SizedBox(height: 12),
          TeachingActionPill(
            label: buttonLabel,
            icon: Icons.arrow_forward_rounded,
            backgroundColor: AppColors.brandCyan,
            foregroundColor: AppColors.inkNavy,
            borderColor: AppColors.inkNavy,
            shadowColor: AppColors.cyanDeepAccent,
            onTap: onContinue,
          ),
        ],
      ),
    );
  }
}

class PauseSessionModal extends StatelessWidget {
  const PauseSessionModal({
    super.key,
    required this.levelTitle,
    required this.onResume,
    required this.onExit,
  });

  final String levelTitle;
  final VoidCallback onResume;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return ModalBackdrop(
      child: Container(
        width: 336,
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        decoration: BoxDecoration(
          color: AppColors.surfaceNight,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.borderNight, width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowNight,
              offset: Offset(0, 6),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Juego en pausa',
              style: AppTypography.headingLarge(fontSize: 22),
            ),
            const SizedBox(height: 6),
            Text(
              levelTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySubtitle(fontSize: 13.5),
            ),
            const SizedBox(height: 16),
            PuenteButton(
              label: 'Continuar',
              height: 46,
              backgroundColor: AppColors.brandGreen,
              shadowColor: AppColors.brandGreenShadow,
              onPressed: onResume,
            ),
            const SizedBox(height: 10),
            PuenteButton(
              label: 'Salir del nivel',
              height: 44,
              backgroundColor: AppColors.brandPink,
              shadowColor: AppColors.brandPinkShadow,
              onPressed: onExit,
            ),
          ],
        ),
      ),
    );
  }
}

class ExitConfirmModal extends StatelessWidget {
  const ExitConfirmModal({
    super.key,
    required this.onCancel,
    required this.onConfirmExit,
  });

  final VoidCallback onCancel;
  final VoidCallback onConfirmExit;

  @override
  Widget build(BuildContext context) {
    return ModalBackdrop(
      child: Container(
        width: 344,
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.inkNavy, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '¿Salir de la lección?',
              textAlign: TextAlign.center,
              style: AppTypography.headingLarge(
                color: AppColors.inkNavy,
                fontSize: 21,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'El progreso de esta sesión no se guardará hasta completar las 5 palabras.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySubtitle(
                color: AppColors.textSoft,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: PuenteButton(
                    label: 'Seguir',
                    height: 44,
                    backgroundColor: AppColors.brandPurple,
                    shadowColor: AppColors.inkNavy,
                    onPressed: onCancel,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PuenteButton(
                    label: 'Salir',
                    height: 44,
                    backgroundColor: AppColors.brandPink,
                    shadowColor: AppColors.brandPinkShadow,
                    onPressed: onConfirmExit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class LevelCompleteModal extends StatelessWidget {
  const LevelCompleteModal({
    super.key,
    required this.planetName,
    required this.levelNumber,
    required this.isSaving,
    required this.saveErrorMessage,
    required this.unlockedBadges,
    required this.unlockedRewards,
    required this.onRetrySave,
    required this.onFinish,
  });

  final String planetName;
  final int levelNumber;
  final bool isSaving;
  final String? saveErrorMessage;
  final List<String> unlockedBadges;
  final List<AvatarRewardDto> unlockedRewards;
  final VoidCallback onRetrySave;
  final VoidCallback onFinish;

  bool get _hasLoot => unlockedBadges.isNotEmpty || unlockedRewards.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return ModalBackdrop(
      child: Container(
        width: _hasLoot ? 560 : 340,
        height: _hasLoot ? 300 : null,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceNight,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.brandYellow, width: 3),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowNight,
              offset: Offset(0, 6),
              blurRadius: 0,
            ),
          ],
        ),
        child: _hasLoot
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 190, child: _summary(expand: true)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _LootPanel(
                      badgeIds: unlockedBadges,
                      rewards: unlockedRewards,
                    ),
                  ),
                ],
              )
            : _summary(expand: false),
      ),
    );
  }

  /// Trophy, title, save status and the exit button.
  Widget _summary({required bool expand}) {
    final children = <Widget>[
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.brandYellow,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.inkNavy, width: 3),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowNight,
              offset: Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: const Icon(
          Icons.emoji_events_rounded,
          color: AppColors.inkNavy,
          size: 36,
        ),
      ),
      const SizedBox(height: 12),
      Text(
        '¡Nivel $levelNumber completado!',
        textAlign: TextAlign.center,
        maxLines: 2,
        style: AppTypography.headingLarge(fontSize: 21).copyWith(height: 1.15),
      ),
      const SizedBox(height: 4),
      Text(
        planetName,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodySubtitle(
          color: AppColors.brandCyan,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 10),
      _saveStatus(),
      if (expand) const Spacer() else const SizedBox(height: 14),
      SizedBox(
        width: double.infinity,
        child: PuenteButton(
          label: 'Volver al planeta',
          height: 46,
          backgroundColor: AppColors.brandPink,
          shadowColor: AppColors.brandPinkShadow,
          onPressed: onFinish,
        ),
      ),
    ];

    return Column(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: children,
    );
  }

  Widget _saveStatus() {
    if (isSaving) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.brandCyan,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Guardando progreso…',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                color: AppColors.textLight,
                fontSize: 12,
              ),
            ),
          ),
        ],
      );
    }
    if (saveErrorMessage != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            saveErrorMessage!,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption(
              color: AppColors.brandPink,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          TeachingActionPill(label: 'Reintentar', onTap: onRetrySave),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

/// Right-hand showcase: new badges as large artwork, avatar gifts below.
class _LootPanel extends StatelessWidget {
  const _LootPanel({required this.badgeIds, required this.rewards});

  final List<String> badgeIds;
  final List<AvatarRewardDto> rewards;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.nightBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderNight, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badgeIds.isNotEmpty) ...[
            _SectionTitle(
              label: badgeIds.length == 1
                  ? '¡Nueva insignia!'
                  : '¡${badgeIds.length} insignias nuevas!',
              color: AppColors.brandYellow,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: badgeIds.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _NewBadgeTile(badgeId: badgeIds[i]),
              ),
            ),
          ],
          if (badgeIds.isNotEmpty && rewards.isNotEmpty)
            const SizedBox(height: 10),
          if (rewards.isNotEmpty) ...[
            _SectionTitle(
              label: 'Regalos para tu avatar',
              color: AppColors.brandGreen,
            ),
            const SizedBox(height: 8),
            if (badgeIds.isEmpty)
              Expanded(child: SingleChildScrollView(child: _rewardWrap()))
            else
              SizedBox(
                height: 30,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: rewards.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => _RewardChip(label: rewards[i].label),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _rewardWrap() => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final r in rewards) _RewardChip(label: r.label)],
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.headingMedium(color: color, fontSize: 15),
    );
  }
}

class _NewBadgeTile extends ConsumerWidget {
  const _NewBadgeTile({required this.badgeId});

  final String badgeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = ref
        .watch(badgesProvider)
        .badges
        .where((b) => b.id == badgeId)
        .firstOrNull;

    return Container(
      width: 104,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceNight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.brandYellow, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowNight,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.brandYellow.withValues(alpha: 0.35),
                    AppColors.brandYellow.withValues(alpha: 0),
                  ],
                ),
              ),
              child: Center(
                child: def == null
                    ? const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.brandYellow,
                        size: 40,
                      )
                    : Image.asset(def.assetPath, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 30,
            child: Center(
              child: Text(
                def?.title ?? badgeId,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.caption(
                  color: AppColors.surfaceWhite,
                  fontSize: 12,
                ).copyWith(height: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceNight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandGreen, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.card_giftcard_rounded,
            color: AppColors.brandGreen,
            size: 14,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.caption(
              color: AppColors.surfaceWhite,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dimmed full-screen layer that centres a Figma-sized modal card.
class ModalBackdrop extends StatelessWidget {
  const ModalBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.shadowNight.withValues(alpha: 0.65),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      // Scale the Figma-sized card down on short screens (e.g. Galaxy S9
      // landscape) instead of overflowing; never scales up.
      child: FittedBox(fit: BoxFit.scaleDown, child: child),
    );
  }
}
