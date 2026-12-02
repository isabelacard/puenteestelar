import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/haptics/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/box_hardware_service.dart';
import '../../domain/word_catalog.dart';
import '../../providers/teaching_session_provider.dart';
import 'letter_slots_row.dart';

/// Collapsible hardware simulator & ESP32 diagnostic drawer.
/// Lets the user play and test every NFC card and physical button without the ESP32 box,
/// and shows real-time WebSocket logs + LED slot commands sent to the ESP32.
class HardwareSimulatorSheet extends ConsumerStatefulWidget {
  const HardwareSimulatorSheet({
    super.key,
    required this.onClose,
  });

  final VoidCallback onClose;

  @override
  ConsumerState<HardwareSimulatorSheet> createState() =>
      _HardwareSimulatorSheetState();
}

class _HardwareSimulatorSheetState
    extends ConsumerState<HardwareSimulatorSheet> {
  bool _showFullAlphabet = false;

  @override
  Widget build(BuildContext context) {
    final hw = ref.watch(boxHardwareProvider);
    final hwNotifier = ref.read(boxHardwareProvider.notifier);
    final session = ref.watch(teachingSessionProvider);
    final sessionNotifier = ref.read(teachingSessionProvider.notifier);

    final isCaregiverSpell = session.step == TeachingStep.caregiverIntro ||
        session.step == TeachingStep.caregiverSpell;
    final isChildSpell = session.step == TeachingStep.childSpell;
    final isValidating =
        session.step == TeachingStep.caregiverSignValidating ||
            session.step == TeachingStep.childWhiteboardValidating;

    final deckLabel = isChildSpell ? 'Abecedario (Slot 2)' : 'Dactilológico (Slot 1)';
    final deckCode = isChildSpell ? 'ABC' : 'DT';

    final quickLetters = _buildQuickLetters(session.currentWord);

    final (syncColor, syncLabel) = hw.isEsp32Synced
        ? (AppColors.brandGreen, 'ESP32 sincronizado')
        : (hw.status == BoxConnectionStatus.connecting ||
                (hw.status == BoxConnectionStatus.connected &&
                    hw.esp32Sync == Esp32SyncStatus.checking))
            ? (AppColors.brandYellow, 'Sincronizando ESP32...')
            : (
                AppColors.brandPink,
                hw.status == BoxConnectionStatus.connected
                    ? 'ESP32 sin respuesta'
                    : 'ESP32 desconectado',
              );

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: 230,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.nightBg.withValues(alpha: 0.97),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          border: Border.all(color: AppColors.borderNight, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 18,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: syncColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$syncLabel · Slot ${hw.activeSlot} · CMD: ${hw.lastCommandSent ?? '-'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.badgeLabel(
                      color: AppColors.surfaceWhite,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _MiniActionChip(
                  label: 'PING',
                  color: AppColors.brandPurple,
                  onTap: hwNotifier.ping,
                ),
                const SizedBox(width: 6),
                _MiniActionChip(
                  label: 'Reconectar',
                  color: AppColors.surfaceNight,
                  onTap: () => hwNotifier.connect(room: hw.room),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () {
                    AppHaptics.buttonTap();
                    widget.onClose();
                  },
                  child: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textLight,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Body
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left: Interactive NFC or Button simulator
                  Expanded(
                    flex: 3,
                    child: isValidating
                        ? _ValidationSimulatorPanel(
                            onApprove: () =>
                                hwNotifier.simulateButton(approved: true),
                            onReject: () =>
                                hwNotifier.simulateButton(approved: false),
                          )
                        : (isCaregiverSpell || isChildSpell)
                            ? _NfcSimulatorPanel(
                                deckLabel: deckLabel,
                                isDactylology: !isChildSpell,
                                showFullAlphabet: _showFullAlphabet,
                                quickLetters: quickLetters,
                                onToggleFull: () => setState(
                                  () => _showFullAlphabet = !_showFullAlphabet,
                                ),
                                onScanChar: (ch) => hwNotifier.simulateNfcCard(
                                  ch,
                                  deck: deckCode,
                                ),
                                onAutoFillCorrect: () {
                                  final target = session.currentWord.letters;
                                  final entered = session.enteredLetters;
                                  for (int i = 0; i < target.length; i++) {
                                    if (i < entered.length &&
                                        entered[i] == null) {
                                      hwNotifier.simulateNfcCard(
                                        target[i],
                                        deck: deckCode,
                                      );
                                    }
                                  }
                                },
                                onBackspace: sessionNotifier.removeLastLetter,
                              )
                            : Center(
                                child: Text(
                                  'Esperando acción en pantalla o evento del ESP32.',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySubtitle(
                                    color: AppColors.textLight,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                  ),

                  const SizedBox(width: 12),

                  // Right: Hardware serial/WS log
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.cosmicBgOuter,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderNight),
                      ),
                      child: hw.logs.isEmpty
                          ? Center(
                              child: Text(
                                'Sin eventos ESP32 todavía',
                                style: AppTypography.caption(fontSize: 11),
                              ),
                            )
                          : ListView.builder(
                              itemCount: hw.logs.length,
                              itemBuilder: (context, idx) {
                                return Text(
                                  hw.logs[idx],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textLight,
                                    fontFamily: 'monospace',
                                    fontSize: 10.5,
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _buildQuickLetters(WordEntry word) {
    final result = <String>[];
    for (final ch in word.letters) {
      if (!result.contains(ch)) result.add(ch);
    }
    const distractors = ['E', 'O', 'S', 'L', 'R', 'T', 'N', 'P'];
    for (final d in distractors) {
      if (result.length >= 10) break;
      if (!result.contains(d)) result.add(d);
    }
    return result;
  }
}

class _ValidationSimulatorPanel extends StatelessWidget {
  const _ValidationSimulatorPanel({
    required this.onApprove,
    required this.onReject,
  });

  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              AppHaptics.buttonTap();
              onApprove();
            },
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.brandGreen,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.inkNavy, width: 2.5),
              ),
              alignment: Alignment.center,
              child: Text(
                'Botón Verde\n(BTN: BIEN)',
                textAlign: TextAlign.center,
                style: AppTypography.buttonLabel(
                  color: AppColors.inkNavy,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () {
              AppHaptics.buttonTap();
              onReject();
            },
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.brandPink,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.inkNavy, width: 2.5),
              ),
              alignment: Alignment.center,
              child: Text(
                'Botón Rojo\n(BTN: MAL)',
                textAlign: TextAlign.center,
                style: AppTypography.buttonLabel(
                  color: AppColors.surfaceWhite,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NfcSimulatorPanel extends StatelessWidget {
  const _NfcSimulatorPanel({
    required this.deckLabel,
    required this.isDactylology,
    required this.showFullAlphabet,
    required this.quickLetters,
    required this.onToggleFull,
    required this.onScanChar,
    required this.onAutoFillCorrect,
    required this.onBackspace,
  });

  final String deckLabel;
  final bool isDactylology;
  final bool showFullAlphabet;
  final List<String> quickLetters;
  final VoidCallback onToggleFull;
  final ValueChanged<String> onScanChar;
  final VoidCallback onAutoFillCorrect;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final chars = showFullAlphabet
        ? [...WordCatalog.spanishAlphabet, ...WordCatalog.accentedVowels]
        : quickLetters;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Simular tarjeta NFC · $deckLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption(
                  color: AppColors.brandCyan,
                  fontSize: 11.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _MiniActionChip(
              label: showFullAlphabet ? 'Sugeridas' : 'Todas A-Z',
              color: AppColors.surfaceNight,
              onTap: onToggleFull,
            ),
            const SizedBox(width: 6),
            _MiniActionChip(
              label: 'Borrar ⌫',
              color: AppColors.brandPink,
              onTap: onBackspace,
            ),
            const SizedBox(width: 6),
            _MiniActionChip(
              label: 'Autocompletar',
              color: AppColors.brandGreen,
              textColor: AppColors.inkNavy,
              onTap: onAutoFillCorrect,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final ch in chars)
                  GestureDetector(
                    onTap: () {
                      AppHaptics.buttonTap();
                      onScanChar(ch);
                    },
                    child: Container(
                      width: 40,
                      height: 44,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDactylology
                              ? AppColors.inkNavy
                              : AppColors.brandPurpleBright,
                          width: 2,
                        ),
                      ),
                      child: isDactylology
                          ? DactylologyHandGlyph(char: ch)
                          : Center(
                              child: Text(
                                ch,
                                style: AppTypography.badgeLabel(
                                  color: AppColors.brandPurpleBright,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniActionChip extends StatelessWidget {
  const _MiniActionChip({
    required this.label,
    required this.color,
    required this.onTap,
    this.textColor = AppColors.surfaceWhite,
  });

  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.buttonTap();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderNight),
        ),
        child: Text(
          label,
          style: AppTypography.caption(color: textColor, fontSize: 10.5),
        ),
      ),
    );
  }
}
