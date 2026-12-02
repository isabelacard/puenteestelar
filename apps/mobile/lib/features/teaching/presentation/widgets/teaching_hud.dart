import 'package:flutter/material.dart';

import '../../../../core/haptics/app_haptics.dart';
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
/// - Bottom-left: Compact ESP32 sync status dot & simulator trigger
class TeachingHud extends StatelessWidget {
  const TeachingHud({
    super.key,
    required this.activeProfile,
    required this.isChildTurn,
    required this.currentWordIndex,
    required this.totalWords,
    required this.hwStatus,
    this.esp32Sync = Esp32SyncStatus.disconnected,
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
  final Esp32SyncStatus esp32Sync;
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

            // Bottom-left: Compact ESP32 sync dot & simulator trigger
            Positioned(
              left: 14,
              bottom: 6,
              child: _HardwareStatusDot(
                status: hwStatus,
                esp32Sync: esp32Sync,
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

class _HardwareStatusDot extends StatelessWidget {
  const _HardwareStatusDot({
    required this.status,
    required this.esp32Sync,
    required this.onTap,
  });

  final BoxConnectionStatus status;
  final Esp32SyncStatus esp32Sync;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isSynced = status == BoxConnectionStatus.connected &&
        esp32Sync == Esp32SyncStatus.synced;
    final bool isChecking = status == BoxConnectionStatus.connecting ||
        (status == BoxConnectionStatus.connected &&
            esp32Sync == Esp32SyncStatus.checking);

    final (dotColor, borderColor, glowColor, tooltip) = isSynced
        ? (
            AppColors.brandGreen,
            AppColors.brandGreen.withValues(alpha: 0.65),
            AppColors.brandGreen.withValues(alpha: 0.55),
            'ESP32 sincronizado',
          )
        : isChecking
            ? (
                AppColors.brandYellow,
                AppColors.brandYellow.withValues(alpha: 0.55),
                AppColors.brandYellow.withValues(alpha: 0.35),
                'Sincronizando con ESP32...',
              )
            : (
                AppColors.brandPink,
                AppColors.borderNight,
                null,
                status == BoxConnectionStatus.connected
                    ? 'ESP32 sin sincronizar · Simulador'
                    : 'ESP32 desconectado · Simulador',
              );

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.buttonTap();
            onTap();
          },
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.nightBg.withValues(alpha: 0.88),
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1.6),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    boxShadow: glowColor == null
                        ? null
                        : [
                            BoxShadow(
                              color: glowColor,
                              blurRadius: 6,
                              spreadRadius: 0.5,
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
