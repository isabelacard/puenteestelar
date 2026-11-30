import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../characters/providers/team_provider.dart';
import '../data/box_hardware_service.dart';
import '../providers/teaching_session_provider.dart';
import 'widgets/cosmic_landscape_scaffold.dart';
import 'widgets/hardware_simulator_sheet.dart';
import 'widgets/letter_slots_row.dart';
import 'widgets/sign_video_card.dart';
import 'widgets/teaching_hud.dart';
import 'widgets/teaching_modals.dart';
import 'widgets/word_image_card.dart';

/// Interactive Modo Enseñanza experience implementing all 15 Figma landscape screens:
/// Cuidador 1..6, Error, Acierto, Niño 1..6, and Estrellita cosmic background.
class TeachingSessionScreen extends ConsumerStatefulWidget {
  const TeachingSessionScreen({
    super.key,
    required this.planetId,
    required this.levelNumber,
  });

  final String planetId;
  final int levelNumber;

  @override
  ConsumerState<TeachingSessionScreen> createState() =>
      _TeachingSessionScreenState();
}

class _TeachingSessionScreenState
    extends ConsumerState<TeachingSessionScreen> {
  bool _showSimulator = false;
  bool _showExitConfirm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(teachingSessionProvider.notifier).startSession(
            planetId: widget.planetId,
            levelNumber: widget.levelNumber,
          );
    });
  }

  void _exitSession() {
    ref.read(teachingSessionProvider.notifier).endSession();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home/planet/${widget.planetId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(teachingSessionProvider);
    final notifier = ref.read(teachingSessionProvider.notifier);
    final hw = ref.watch(boxHardwareProvider);
    final team = ref.watch(teamProvider);

    final activeProfile =
        session.isChildTurn ? team.child : team.caregiver;
    final hasBlockingModal = session.isPaused ||
        _showExitConfirm ||
        session.step == TeachingStep.caregiverSpellError ||
        session.step == TeachingStep.caregiverSpellSuccess ||
        session.step == TeachingStep.caregiverSignApproved ||
        session.step == TeachingStep.childSpellError ||
        session.step == TeachingStep.childSpellSuccess ||
        session.step == TeachingStep.childWhiteboardValidating ||
        session.step == TeachingStep.childWhiteboardApproved ||
        session.step == TeachingStep.levelComplete;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() => _showExitConfirm = true);
        }
      },
      child: CosmicLandscapeScaffold(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Base step content (Cuidador 1..5, Niño 1..4)
            Positioned.fill(
              child: Padding(
                padding: _bodyPadding(context),
                child: _buildStepBody(
                  session: session,
                  notifier: notifier,
                  caregiverName: team.caregiver.name,
                  childProfile: team.child,
                ),
              ),
            ),

            // Shared HUD (Pause, Close, Turn Pill, Luces de Progreso, Simulador chip)
            TeachingHud(
              activeProfile: activeProfile,
              isChildTurn: session.isChildTurn,
              currentWordIndex: session.wordIndex,
              totalWords: session.words.length,
              hwStatus: hw.status,
              lastCommandSent: hw.lastCommandSent,
              dimmed: hasBlockingModal,
              onPauseTap: () => notifier.setPaused(true),
              onCloseTap: () => setState(() => _showExitConfirm = true),
              onSimulatorTap: () =>
                  setState(() => _showSimulator = !_showSimulator),
            ),

            // Modal overlays matching Figma screens
            if (session.step == TeachingStep.caregiverSpellError ||
                session.step == TeachingStep.childSpellError)
              TeachingFeedbackModal(
                isError: true,
                title: '¡Ups, intenta otra vez!',
                subtitle:
                    'Algunas letras son incorrectas, corrígelas y escanea las tarjetas nuevamente.',
                buttonLabel: 'Entendido',
                onContinue: notifier.dismissSpellingError,
              ),

            if (session.step == TeachingStep.caregiverSpellSuccess)
              TeachingFeedbackModal(
                isError: false,
                title: '¡Bien hecho!',
                subtitle:
                    'Deletreaste correctamente la palabra, continúa con la siguiente fase.',
                buttonLabel: 'Continuar',
                onContinue: notifier.proceedAfterCaregiverSpellSuccess,
              ),

            if (session.step == TeachingStep.caregiverSignApproved)
              TeachingFeedbackModal(
                isError: false,
                title: '¡Bien hecho!',
                subtitle:
                    'Realizaste correctamente la seña, pasa al siguiente turno.',
                buttonLabel: 'Entendido',
                onContinue: notifier.proceedAfterCaregiverSignApproved,
              ),

            if (session.step == TeachingStep.childSpellSuccess)
              LscCelebrationModal(
                word: session.currentWord,
                buttonLabel: 'Continuar',
                onContinue: notifier.proceedAfterChildSpellSuccess,
              ),

            if (session.step == TeachingStep.childWhiteboardValidating)
              WhiteboardWaitingModal(
                onApproveFallback: () => notifier.handleValidationResult(true),
                onRejectFallback: () => notifier.handleValidationResult(false),
              ),

            if (session.step == TeachingStep.childWhiteboardApproved)
              LscCelebrationModal(
                word: session.currentWord,
                buttonLabel: session.wordIndex < session.words.length - 1
                    ? 'Siguiente palabra'
                    : 'Finalizar nivel',
                onContinue: () => notifier.proceedAfterChildWhiteboardApproved(),
              ),

            if (session.step == TeachingStep.levelComplete)
              LevelCompleteModal(
                planetName: session.planetName,
                levelNumber: session.levelNumber,
                isSaving: session.isSavingProgress,
                saveErrorMessage: session.saveErrorMessage,
                unlockedBadges: session.unlockedBadges,
                unlockedRewards: session.unlockedRewards,
                onRetrySave: notifier.retrySaveProgress,
                onFinish: _exitSession,
              ),

            if (session.isPaused)
              PauseSessionModal(
                levelTitle:
                    'Nivel ${session.levelNumber}: ${session.levelTitle}',
                onResume: () => notifier.setPaused(false),
                onExit: _exitSession,
              ),

            if (_showExitConfirm)
              ExitConfirmModal(
                onCancel: () => setState(() => _showExitConfirm = false),
                onConfirmExit: _exitSession,
              ),

            if (_showSimulator)
              HardwareSimulatorSheet(
                onClose: () => setState(() => _showSimulator = false),
              ),
          ],
        ),
      ),
    );
  }

  /// Side gutters leave room for the HUD (buttons left, progress lights right);
  /// vertical padding shrinks on short landscape phones (e.g. Galaxy S9).
  EdgeInsets _bodyPadding(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final compact = h < 400;
    return EdgeInsets.fromLTRB(76, compact ? 12 : 18, 86, compact ? 8 : 16);
  }

  Widget _buildStepBody({
    required TeachingSessionState session,
    required TeachingSessionNotifier notifier,
    required String caregiverName,
    required dynamic childProfile,
  }) {
    switch (session.step) {
      case TeachingStep.caregiverIntro:
        return _CaregiverIntroView(
          // Key per word so the 10 s countdown restarts on every new word.
          key: ValueKey('intro-${session.wordIndex}'),
          session: session,
          paused: session.isPaused || _showExitConfirm || _showSimulator,
          onRevealHint: notifier.revealWordHint,
          onStartSpelling: notifier.enterSpellingFromIntro,
        );

      case TeachingStep.caregiverSpell:
      case TeachingStep.caregiverSpellError:
      case TeachingStep.caregiverSpellSuccess:
        return _CaregiverSpellView(
          session: session,
          onRevealHint: notifier.revealWordHint,
          onSlotTap: notifier.clearSlotAt,
          onOpenSimulator: () => setState(() => _showSimulator = true),
        );

      case TeachingStep.caregiverSignWatch:
      case TeachingStep.caregiverSignApproved:
        return _CaregiverSignView(
          session: session,
          childName: childProfile.name as String,
          isValidating: false,
          onToggleSlow: notifier.toggleSlowMode,
          onValidate: notifier.startCaregiverSignValidation,
        );

      case TeachingStep.caregiverSignValidating:
        return _CaregiverSignView(
          session: session,
          childName: childProfile.name as String,
          isValidating: true,
          onToggleSlow: null,
          onValidate: null,
          onApproveFallback: () => notifier.handleValidationResult(true),
          onRejectFallback: () => notifier.handleValidationResult(false),
        );

      case TeachingStep.childTurnHandoff:
        return _ChildHandoffView(
          childName: childProfile.name as String,
          childProfile: childProfile,
          onStart: notifier.startChildSpelling,
        );

      case TeachingStep.childSpell:
      case TeachingStep.childSpellError:
      case TeachingStep.childSpellSuccess:
        return _ChildSpellView(
          session: session,
          onSlotTap: notifier.clearSlotAt,
          onOpenSimulator: () => setState(() => _showSimulator = true),
        );

      case TeachingStep.childWhiteboard:
      case TeachingStep.childWhiteboardValidating:
      case TeachingStep.childWhiteboardApproved:
        return _ChildWhiteboardView(
          caregiverName: caregiverName,
          retryNotice: session.retryNotice,
          onValidate: notifier.startChildWhiteboardValidation,
        );

      case TeachingStep.levelComplete:
        return const SizedBox.shrink();
    }
  }
}

/// How long the word is shown before spelling starts on its own.
const Duration _introDuration = Duration(seconds: 10);

/// Screen `Cuidador 1` (`1256:6050`)
///
/// Shows the word for [_introDuration], then moves to spelling by itself.
/// After half that time a "Comenzar escaneo" pill appears so players can skip.
/// Scanning a card at any moment also skips (handled in the notifier).
class _CaregiverIntroView extends StatefulWidget {
  const _CaregiverIntroView({
    super.key,
    required this.session,
    required this.paused,
    required this.onRevealHint,
    required this.onStartSpelling,
  });

  final TeachingSessionState session;
  final bool paused;
  final VoidCallback onRevealHint;
  final VoidCallback onStartSpelling;

  @override
  State<_CaregiverIntroView> createState() => _CaregiverIntroViewState();
}

class _CaregiverIntroViewState extends State<_CaregiverIntroView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _countdown;
  bool _showSkip = false;

  @override
  void initState() {
    super.initState();
    // preserve: this is a real-time countdown, so it must keep its 10 s even
    // when the phone has animations disabled (Flutter would run it ~20x faster).
    _countdown = AnimationController(
      vsync: this,
      duration: _introDuration,
      animationBehavior: AnimationBehavior.preserve,
    )
      ..addListener(_onTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onStartSpelling();
      });
    if (!widget.paused) _countdown.forward();
  }

  void _onTick() {
    final show = _countdown.value >= 0.5;
    if (show != _showSkip) setState(() => _showSkip = show);
  }

  @override
  void didUpdateWidget(covariant _CaregiverIntroView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused == widget.paused) return;
    widget.paused ? _countdown.stop() : _countdown.forward();
  }

  @override
  void dispose() {
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const _StepTitle('Forma la Palabra', fontSize: 32),
        _FitSlot(
          child: WordImageCard(
            word: widget.session.currentWord,
            size: 194,
            hintRevealed: widget.session.hintRevealedForCurrentWord,
            onRevealHint: widget.onRevealHint,
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text(
            'Busca las tarjetas en dactilológico dentro de la caja y escanéalas en orden para formar la palabra.',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySubtitle(
              color: AppColors.surfaceWhite,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Space for the pill is always reserved so nothing jumps when it fades in.
        Stack(
          alignment: Alignment.center,
          children: [
            IgnorePointer(
              ignoring: !_showSkip,
              child: AnimatedOpacity(
                opacity: _showSkip ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TeachingActionPill(
                    label: 'Comenzar escaneo',
                    icon: Icons.nfc_rounded,
                    backgroundColor: AppColors.brandYellow,
                    foregroundColor: AppColors.inkNavy,
                    shadowColor: AppColors.brandYellowShadow,
                    onTap: widget.onStartSpelling,
                  ),
                ),
              ),
            ),
            if (!_showSkip)
              SizedBox(
                width: 140,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: AnimatedBuilder(
                    animation: _countdown,
                    builder: (context, _) => LinearProgressIndicator(
                      value: _countdown.value,
                      minHeight: 4,
                      backgroundColor: AppColors.borderNight,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.brandYellow,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Screens `Cuidador 2` (`1324:5968`) & `Cuidador 3` (`1340:5333`)
class _CaregiverSpellView extends StatelessWidget {
  const _CaregiverSpellView({
    required this.session,
    required this.onRevealHint,
    required this.onSlotTap,
    required this.onOpenSimulator,
  });

  final TeachingSessionState session;
  final VoidCallback onRevealHint;
  final ValueChanged<int> onSlotTap;
  final VoidCallback onOpenSimulator;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const _StepTitle('Forma la Palabra', fontSize: 32),
        _FitSlot(
          child: WordImageCard(
            word: session.currentWord,
            size: 162,
            hintRevealed: session.hintRevealedForCurrentWord,
            onRevealHint: onRevealHint,
          ),
        ),
        GestureDetector(
          onTap: onOpenSimulator,
          child: LetterSlotsRow(
            mode: LetterSlotMode.dactylology,
            enteredLetters: session.enteredLetters,
            wrongIndices: session.wrongIndices,
            // Blink + fade only once the error modal is dismissed.
            animateWrong: session.step == TeachingStep.caregiverSpell ||
                session.step == TeachingStep.childSpell,
            onSlotTap: onSlotTap,
          ),
        ),
      ],
    );
  }
}

/// Screens `Cuidador 4` (`1340:5784`) & `Cuidador 5` (`1351:5930`)
class _CaregiverSignView extends StatelessWidget {
  const _CaregiverSignView({
    required this.session,
    required this.childName,
    required this.isValidating,
    required this.onToggleSlow,
    required this.onValidate,
    this.onApproveFallback,
    this.onRejectFallback,
  });

  final TeachingSessionState session;
  final String childName;
  final bool isValidating;
  final VoidCallback? onToggleSlow;
  final VoidCallback? onValidate;
  final VoidCallback? onApproveFallback;
  final VoidCallback? onRejectFallback;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _StepTitle('Haz la Seña', fontSize: 30),
            const SizedBox(height: 2),
            Text(
              session.retryNotice ??
                  'Mira con atención y luego muéstrale a $childName.',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySubtitle(
                color: session.retryNotice != null
                    ? AppColors.brandYellow
                    : AppColors.surfaceWhite,
                fontSize: 13.5,
                fontWeight: session.retryNotice != null
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
          ],
        ),

        _FitSlot(
          child: isValidating
          ? Container(
            width: 316,
            height: 214,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.validationCardBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.brandPurple, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.inkNavy,
                  offset: Offset(0, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const PinkValidationSpinner(),
                const SizedBox(height: 10),
                Text(
                  'Esperando validación...',
                  textAlign: TextAlign.center,
                  style: AppTypography.headingMedium(
                    color: AppColors.surfaceWhite,
                    fontSize: 19,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Presiona el botón verde para aprobar o el botón rojo para reprobar.',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption(
                    color: AppColors.textLight,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          )
          : SignVideoCard(
            word: session.currentWord,
            width: 288,
            height: 214,
            isSlow: session.isSlowMode,
            replayNonce: session.replayNonce,
          ),
        ),

        // Bottom pills: Lento, Validar (video loops by default, no replay)
        _ScaleDownRow(
          children: [
            TeachingActionPill(
              label: 'Lento',
              icon: Icons.slow_motion_video_rounded,
              backgroundColor: isValidating
                  ? AppColors.pillMutedBg
                  : (session.isSlowMode
                      ? AppColors.brandCyan
                      : AppColors.surfaceWhite),
              foregroundColor: AppColors.inkNavy,
              borderColor: AppColors.inkNavy,
              shadowColor: AppColors.inkNavy,
              onTap: onToggleSlow,
            ),
            const SizedBox(width: 12),
            if (isValidating) ...[
              TeachingActionPill(
                label: 'Reprobar',
                icon: Icons.close_rounded,
                backgroundColor: AppColors.brandPink,
                foregroundColor: AppColors.surfaceWhite,
                borderColor: AppColors.inkNavy,
                shadowColor: AppColors.brandPinkShadow,
                onTap: onRejectFallback,
              ),
              const SizedBox(width: 8),
              TeachingActionPill(
                label: 'Aprobar',
                icon: Icons.check_rounded,
                backgroundColor: AppColors.brandCyan,
                foregroundColor: AppColors.inkNavy,
                borderColor: AppColors.inkNavy,
                shadowColor: AppColors.cyanDeepAccent,
                onTap: onApproveFallback,
              ),
            ] else
              TeachingActionPill(
                label: 'Validar',
                icon: Icons.check_rounded,
                backgroundColor: AppColors.surfaceWhite,
                foregroundColor: AppColors.inkNavy,
                borderColor: AppColors.inkNavy,
                shadowColor: AppColors.inkNavy,
                onTap: onValidate,
              ),
          ],
        ),
      ],
    );
  }
}

/// Screen `Niño 1` (`1351:9146`)
class _ChildHandoffView extends StatelessWidget {
  const _ChildHandoffView({
    required this.childName,
    required this.childProfile,
    required this.onStart,
  });

  final String childName;
  final dynamic childProfile;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _StepTitle('Haz la Seña', fontSize: 30),
            const SizedBox(height: 2),
            Text(
              'Mira con atención y luego muéstrale a $childName.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySubtitle(
                color: AppColors.surfaceWhite,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
        _FitSlot(
          child: ChildTurnHandoffCard(
            childProfile: childProfile,
            onStart: onStart,
          ),
        ),
      ],
    );
  }
}

/// Screen `Niño 2` (`1351:9325`)
class _ChildSpellView extends StatelessWidget {
  const _ChildSpellView({
    required this.session,
    required this.onSlotTap,
    required this.onOpenSimulator,
  });

  final TeachingSessionState session;
  final ValueChanged<int> onSlotTap;
  final VoidCallback onOpenSimulator;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const _StepTitle('Forma la Palabra', fontSize: 32),
        _FitSlot(
          child: SignVideoCard(
            word: session.currentWord,
            width: 242,
            height: 170,
          ),
        ),
        GestureDetector(
          onTap: onOpenSimulator,
          child: LetterSlotsRow(
            mode: LetterSlotMode.alphabet,
            enteredLetters: session.enteredLetters,
            wrongIndices: session.wrongIndices,
            // Blink + fade only once the error modal is dismissed.
            animateWrong: session.step == TeachingStep.caregiverSpell ||
                session.step == TeachingStep.childSpell,
            onSlotTap: onSlotTap,
          ),
        ),
      ],
    );
  }
}

/// Screen `Niño 4` (`1359:9964`) — purely illustrative physical whiteboard prompt.
class _ChildWhiteboardView extends StatelessWidget {
  const _ChildWhiteboardView({
    required this.caregiverName,
    required this.retryNotice,
    required this.onValidate,
  });

  final String caregiverName;
  final String? retryNotice;
  final VoidCallback onValidate;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _StepTitle('Escribe en el Tablero', fontSize: 30),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Text(
                retryNotice ??
                    'Usa el tablero de la caja y muéstrale lo que escribiste a $caregiverName. Espera a que valide la palabra.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySubtitle(
                  color: retryNotice != null
                      ? AppColors.brandYellow
                      : AppColors.surfaceWhite,
                  fontSize: 13,
                  fontWeight:
                      retryNotice != null ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Image.asset(
              'assets/images/teaching/whiteboard_box.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
        TeachingActionPill(
          label: 'Validar',
          icon: Icons.check_rounded,
          backgroundColor: AppColors.surfaceWhite,
          foregroundColor: AppColors.inkNavy,
          borderColor: AppColors.inkNavy,
          shadowColor: AppColors.inkNavy,
          onTap: onValidate,
        ),
      ],
    );
  }
}

/// Big lavender step title; scales down instead of wrapping on narrow screens.
class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text, {required this.fontSize});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 400;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        style: AppTypography.displayHero(
          color: AppColors.lavenderBg,
          fontSize: compact ? fontSize * 0.85 : fontSize,
        ),
      ),
    );
  }
}

/// Takes the leftover height of a step column and scales the Figma-sized
/// [child] down (never up) so it fits any screen without overflowing.
class _FitSlot extends StatelessWidget {
  const _FitSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      ),
    );
  }
}

/// Row of action pills that shrinks as a whole when the width is tight.
class _ScaleDownRow extends StatelessWidget {
  const _ScaleDownRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}
