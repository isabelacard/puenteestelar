import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/alien_avatar.dart';
import '../../../../core/widgets/puente_icon_button.dart';
import '../../../characters/domain/character_model.dart';
import '../../data/box_hardware_service.dart';

/// Top and right HUD shared across all Modo Enseñanza screens:
/// - Top-left: Pause (||) + Close (X)
/// - Top-right: Turn indicator pill (`Turno de {name}`)
/// - Right edge: 5-word vertical progress lights (`Luces de progreso`)
/// - Bottom-left: Discreet ESP32 hardware / simulator pill
class TeachingHud extends StatelessWidget {
  const TeachingHud({
    super.key,
    required this.activeProfile,
    required this.isChildTurn,
    required this.currentWordIndex,
    required this.totalWords,
    required this.hwStatus,
    required this.lastCommandSent,
    required this.onPauseTap,
    required this.onCloseTap,
    required this.onSimulatorTap,
    this.dimmed = false,
  });

  final CharacterProfile activeProfile;
  final bool isChildTurn;
  final int currentWordIndex;
  final int totalWords;
  final BoxConnectionStatus hwStatus;
  final String? lastCommandSent;
  final VoidCallback onPauseTap;
  final VoidCallback onCloseTap;
  final VoidCallback onSimulatorTap;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: dimmed,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: dimmed ? 0.35 : 1.0,
        child: Stack(
          children: [
            // Top-left: Pause + Close
            Positioned(
              top: 16,
              left: 20,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PuenteIconButton(
                    icon: Icons.pause_rounded,
                    variant: PuenteIconButtonVariant.purple,
                    tooltip: 'Pausar',
                    onPressed: onPauseTap,
                  ),
                  const SizedBox(width: 10),
                  PuenteIconButton(
                    icon: Icons.close_rounded,
                    variant: PuenteIconButtonVariant.pink,
                    tooltip: 'Salir del nivel',
                    onPressed: onCloseTap,
                  ),
                ],
              ),
            ),

            // Top-right: Turn indicator pill
            Positioned(
              top: 12,
              right: 20,
              child: TurnIndicatorPill(
                profile: activeProfile,
                isChildTurn: isChildTurn,
              ),
            ),

            // Right center: Luces de progreso (1..5)
            Positioned(
              right: 20,
              top: 98,
              bottom: 36,
              child: Center(
                child: WordProgressLights(
                  currentWordIndex: currentWordIndex,
                  totalWords: totalWords,
                ),
              ),
            ),

            // Bottom-left: Subtle ESP32 / Simulator trigger
            Positioned(
              left: 20,
              bottom: 12,
              child: _HardwareStatusChip(
                status: hwStatus,
                lastCommand: lastCommandSent,
                onTap: onSimulatorTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TurnIndicatorPill extends StatelessWidget {
  const TurnIndicatorPill({
    super.key,
    required this.profile,
    required this.isChildTurn,
  });

  final CharacterProfile profile;
  final bool isChildTurn;

  @override
  Widget build(BuildContext context) {
    final bg = isChildTurn ? AppColors.brandCyan : AppColors.brandYellow;

    return Container(
      height: 38,
      constraints: const BoxConstraints(maxWidth: 168),
      padding: const EdgeInsets.fromLTRB(4, 3, 12, 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.inkNavy, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.inkNavy,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.inkNavy, width: 2),
            ),
            padding: const EdgeInsets.all(1.5),
            child: ClipOval(
              child: AlienAvatar(
                profile: profile,
                headOnly: true,
              ),
            ),
          ),
          const SizedBox(width: 7),
          // "Turno de" stacked above the name so the full name fits; very
          // long names shrink instead of being cut with an ellipsis.
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Turno de',
                  maxLines: 1,
                  style: AppTypography.caption(
                    color: AppColors.inkNavy,
                    fontSize: 9.5,
                  ).copyWith(height: 1.05),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    profile.name,
                    maxLines: 1,
                    style: AppTypography.buttonLabel(
                      color: AppColors.inkNavy,
                      fontSize: 13.5,
                    ).copyWith(height: 1.1),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WordProgressLights extends StatelessWidget {
  const WordProgressLights({
    super.key,
    required this.currentWordIndex,
    required this.totalWords,
  });

  final int currentWordIndex;
  final int totalWords;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.nightBg,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.borderNight, width: 2.8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < totalWords; i++) ...[
            if (i > 0) const SizedBox(height: 9),
            _ProgressDot(
              number: i + 1,
              isCompleted: i < currentWordIndex,
              isCurrent: i == currentWordIndex,
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressDot extends StatelessWidget {
  const _ProgressDot({
    required this.number,
    required this.isCompleted,
    required this.isCurrent,
  });

  final int number;
  final bool isCompleted;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    if (isCompleted) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.brandGreen,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_rounded,
          color: AppColors.surfaceNight,
          size: 14,
        ),
      );
    }

    if (isCurrent) {
      return Container(
        width: 23,
        height: 23,
        decoration: const BoxDecoration(
          color: AppColors.brandCyan,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          '$number',
          style: AppTypography.caption(
            color: AppColors.surfaceNight,
            fontSize: 11,
          ).copyWith(fontWeight: FontWeight.w800),
        ),
      );
    }

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: AppColors.nightBg,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderNight, width: 2.2),
      ),
    );
  }
}

class _HardwareStatusChip extends StatelessWidget {
  const _HardwareStatusChip({
    required this.status,
    required this.lastCommand,
    required this.onTap,
  });

  final BoxConnectionStatus status;
  final String? lastCommand;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (dotColor, label) = switch (status) {
      BoxConnectionStatus.connected => (AppColors.brandGreen, 'Caja WS'),
      BoxConnectionStatus.connecting => (AppColors.brandYellow, 'Conectando'),
      BoxConnectionStatus.error => (AppColors.brandPink, 'Simulador'),
      BoxConnectionStatus.disconnected => (AppColors.brandCyan, 'Simulador'),
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.nightBg.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderNight, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              lastCommand == null ? label : '$label · $lastCommand',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                color: AppColors.textLight,
                fontSize: 11,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.tune_rounded,
              color: AppColors.textLight,
              size: 13,
            ),
          ],
        ),
      ),
    );
  }
}
