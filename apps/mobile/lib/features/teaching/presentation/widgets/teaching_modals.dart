import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      onTap: onTap,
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

    return _ModalBackdrop(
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
    return _ModalBackdrop(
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
    return _ModalBackdrop(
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
    return _ModalBackdrop(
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
    return _ModalBackdrop(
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

  @override
  Widget build(BuildContext context) {
    return _ModalBackdrop(
      child: Container(
        width: 470,
        constraints: const BoxConstraints(maxHeight: 330),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: AppColors.brandYellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: AppColors.inkNavy,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '¡Nivel $levelNumber completado!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headingLarge(fontSize: 21),
                        ),
                        Text(
                          planetName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySubtitle(
                            color: AppColors.brandCyan,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isSaving)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.brandCyan,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Guardando progreso estelar...',
                        style: TextStyle(color: AppColors.textLight),
                      ),
                    ],
                  ),
                )
              else if (saveErrorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          saveErrorMessage!,
                          style: AppTypography.caption(
                            color: AppColors.brandPink,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TeachingActionPill(
                        label: 'Reintentar',
                        onTap: onRetrySave,
                      ),
                    ],
                  ),
                ),

              if (unlockedBadges.isNotEmpty) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Insignias nuevas:',
                    style: AppTypography.caption(
                      color: AppColors.brandYellow,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final badgeId in unlockedBadges)
                      _UnlockedBadgeChip(badgeId: badgeId),
                  ],
                ),
                const SizedBox(height: 10),
              ],

              if (unlockedRewards.isNotEmpty) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Regalos de avatar desbloqueados:',
                    style: AppTypography.caption(
                      color: AppColors.brandGreen,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final reward in unlockedRewards)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.nightBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.brandGreen,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          reward.label,
                          style: AppTypography.caption(
                            color: AppColors.surfaceWhite,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              PuenteButton(
                label: 'Volver al planeta',
                height: 46,
                backgroundColor: AppColors.brandPink,
                shadowColor: AppColors.brandPinkShadow,
                onPressed: onFinish,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnlockedBadgeChip extends ConsumerWidget {
  const _UnlockedBadgeChip({required this.badgeId});

  final String badgeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badges = ref.watch(badgesProvider).badges;
    final def = badges.where((b) => b.id == badgeId).firstOrNull;
    final label = def?.title ?? badgeId;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.nightBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandYellow, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (def != null) ...[
            Image.asset(def.assetPath, width: 18, height: 18),
            const SizedBox(width: 6),
          ],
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

class _ModalBackdrop extends StatelessWidget {
  const _ModalBackdrop({required this.child});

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
