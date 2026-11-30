import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../characters/providers/team_provider.dart';
import '../../teaching/data/box_hardware_service.dart';
import '../../teaching/presentation/widgets/cosmic_landscape_scaffold.dart';
import '../../teaching/presentation/widgets/hardware_simulator_sheet.dart';
import '../../teaching/presentation/widgets/session_complete_sequence.dart';
import '../../teaching/presentation/widgets/sign_video_card.dart';
import '../../teaching/presentation/widgets/step_layout.dart';
import '../../teaching/presentation/widgets/teaching_hud.dart';
import '../../teaching/presentation/widgets/teaching_modals.dart';
import '../../teaching/presentation/widgets/word_image_card.dart';
import '../providers/review_session_provider.dart';

/// Modo Repaso for one completed level (Figma `Repaso cuidador 3/4`,
/// `turno niño 2..8`). The caregiver signs each word from its picture, then
/// the child reads the sign and writes the word on the box's whiteboard.
class ReviewSessionScreen extends ConsumerStatefulWidget {
  const ReviewSessionScreen({
    super.key,
    required this.planetId,
    required this.levelNumber,
  });

  final String planetId;
  final int levelNumber;

  @override
  ConsumerState<ReviewSessionScreen> createState() =>
      _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends ConsumerState<ReviewSessionScreen> {
  bool _showSimulator = false;
  bool _showExitConfirm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(reviewSessionProvider.notifier).startSession(
            planetId: widget.planetId,
            levelNumber: widget.levelNumber,
          );
    });
  }

  void _exitSession() {
    ref.read(reviewSessionProvider.notifier).endSession();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home/planet/${widget.planetId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(reviewSessionProvider);
    final notifier = ref.read(reviewSessionProvider.notifier);
    final hw = ref.watch(boxHardwareProvider);
    final team = ref.watch(teamProvider);

    final step = session.step;
    final hasBlockingModal = session.isPaused ||
        _showExitConfirm ||
        step == ReviewStep.caregiverApproved ||
        step == ReviewStep.childHandoff ||
        step == ReviewStep.childValidating ||
        step == ReviewStep.childApproved ||
        step == ReviewStep.complete;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _showExitConfirm = true);
      },
      child: CosmicLandscapeScaffold(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: Padding(
                padding: _bodyPadding(context),
                child: _buildStepBody(session, notifier, team.caregiver.name),
              ),
            ),

            TeachingHud(
              activeProfile: session.isChildTurn ? team.child : team.caregiver,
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

            if (step == ReviewStep.caregiverApproved)
              TeachingFeedbackModal(
                isError: false,
                title: '¡Bien hecho!',
                subtitle:
                    'Realizaste correctamente la seña, pasa al siguiente turno.',
                buttonLabel: 'Entendido',
                onContinue: notifier.proceedAfterCaregiverApproved,
              ),

            if (step == ReviewStep.childHandoff)
              ModalBackdrop(
                child: ChildTurnHandoffCard(
                  childProfile: team.child,
                  onStart: notifier.startChildTurn,
                ),
              ),

            if (step == ReviewStep.childValidating)
              WhiteboardWaitingModal(
                onApproveFallback: () => notifier.handleValidationResult(true),
                onRejectFallback: () => notifier.handleValidationResult(false),
              ),

            if (step == ReviewStep.childApproved)
              LscCelebrationModal(
                word: session.currentWord,
                buttonLabel:
                    session.isLastWord ? 'Finalizar repaso' : 'Siguiente palabra',
                onContinue: () => notifier.proceedAfterChildApproved(),
              ),

            if (step == ReviewStep.complete)
              SessionCompleteSequence(
                levelNumber: session.levelNumber,
                caregiver: team.caregiver,
                child: team.child,
                isSaving: session.isSavingProgress,
                saveErrorMessage: session.saveErrorMessage,
                rewards: session.unlockedRewards,
                onRetrySave: notifier.retrySaveProgress,
                onFinish: _exitSession,
              ),

            if (session.isPaused)
              PauseSessionModal(
                levelTitle:
                    'Repaso · Nivel ${session.levelNumber}: ${session.levelTitle}',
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

  /// Same gutters as the teaching session so the HUD never overlaps content.
  EdgeInsets _bodyPadding(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 400;
    return EdgeInsets.fromLTRB(76, compact ? 12 : 18, 86, compact ? 8 : 16);
  }

  Widget _buildStepBody(
    ReviewSessionState session,
    ReviewSessionNotifier notifier,
    String caregiverName,
  ) {
    switch (session.step) {
      case ReviewStep.caregiverObserveImage:
        return _ObserveImageView(
          session: session,
          onRevealHint: notifier.revealHint,
          onContinue: notifier.proceedFromObserveImage,
        );

      case ReviewStep.caregiverImitateSign:
      case ReviewStep.caregiverValidating:
      case ReviewStep.caregiverApproved:
      case ReviewStep.childHandoff:
        final validating = session.step == ReviewStep.caregiverValidating;
        final active = session.step == ReviewStep.caregiverImitateSign;
        return _SignStepView(
          title: 'Imita la seña',
          session: session,
          validating: validating,
          onToggleSlow: active ? notifier.toggleSlowMode : null,
          primaryLabel: 'Validar',
          primaryIcon: Icons.check_rounded,
          onPrimary: active ? notifier.startCaregiverValidation : null,
          onApproveFallback: () => notifier.handleValidationResult(true),
          onRejectFallback: () => notifier.handleValidationResult(false),
        );

      case ReviewStep.childObserveSign:
        return _SignStepView(
          title: 'Observa la seña',
          session: session,
          validating: false,
          onToggleSlow: notifier.toggleSlowMode,
          primaryLabel: 'Continuar',
          primaryIcon: Icons.arrow_forward_rounded,
          onPrimary: notifier.proceedFromObserveSign,
        );

      case ReviewStep.childWhiteboard:
      case ReviewStep.childValidating:
      case ReviewStep.childApproved:
        return _WhiteboardView(
          caregiverName: caregiverName,
          retryNotice: session.retryNotice,
          onValidate: session.step == ReviewStep.childWhiteboard
              ? notifier.startChildValidation
              : null,
        );

      case ReviewStep.complete:
        return const SizedBox.shrink();
    }
  }
}

/// `Repaso cuidador 3` (1530:6454): the word's picture, no letters.
class _ObserveImageView extends StatelessWidget {
  const _ObserveImageView({
    required this.session,
    required this.onRevealHint,
    required this.onContinue,
  });

  final ReviewSessionState session;
  final VoidCallback onRevealHint;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const StepTitle('Observa la imagen', fontSize: 30),
        FitSlot(
          child: WordImageCard(
            word: session.currentWord,
            size: 206,
            hintRevealed: session.hintRevealed,
            onRevealHint: onRevealHint,
          ),
        ),
        TeachingActionPill(
          label: 'Continuar',
          icon: Icons.arrow_forward_rounded,
          onTap: onContinue,
        ),
      ],
    );
  }
}

/// `Repaso cuidador 4` (1530:6556), its validation state (1550:4454) and
/// `turno niño 2` (1551:6520): looping sign video with Lento + action.
class _SignStepView extends StatelessWidget {
  const _SignStepView({
    required this.title,
    required this.session,
    required this.validating,
    required this.onToggleSlow,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    this.onApproveFallback,
    this.onRejectFallback,
  });

  final String title;
  final ReviewSessionState session;
  final bool validating;
  final VoidCallback? onToggleSlow;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback? onPrimary;
  final VoidCallback? onApproveFallback;
  final VoidCallback? onRejectFallback;

  @override
  Widget build(BuildContext context) {
    final notice = session.retryNotice;
    return Column(
      children: [
        StepTitle(title, fontSize: 30),
        if (notice != null) ...[
          const SizedBox(height: 2),
          Text(
            notice,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySubtitle(
              color: AppColors.brandYellow,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        FitSlot(
          child: validating
              ? const _ValidatingCard()
              : SignVideoCard(
                  word: session.currentWord,
                  width: 320,
                  height: 226,
                  isSlow: session.isSlowMode,
                  replayNonce: session.replayNonce,
                ),
        ),
        ScaleDownRow(
          children: validating
              ? [
                  // The adult judges the sign: box buttons or these fallbacks.
                  TeachingActionPill(
                    label: 'Reprobar',
                    icon: Icons.close_rounded,
                    backgroundColor: AppColors.brandPink,
                    foregroundColor: AppColors.surfaceWhite,
                    shadowColor: AppColors.brandPinkShadow,
                    onTap: onRejectFallback,
                  ),
                  const SizedBox(width: 12),
                  TeachingActionPill(
                    label: 'Aprobar',
                    icon: Icons.check_rounded,
                    backgroundColor: AppColors.brandCyan,
                    shadowColor: AppColors.cyanDeepAccent,
                    onTap: onApproveFallback,
                  ),
                ]
              : [
                  // The video loops on its own, so there is no Repetir.
                  TeachingActionPill(
                    label: 'Lento',
                    icon: Icons.slow_motion_video_rounded,
                    backgroundColor: session.isSlowMode
                        ? AppColors.brandCyan
                        : AppColors.surfaceWhite,
                    onTap: onToggleSlow,
                  ),
                  const SizedBox(width: 12),
                  TeachingActionPill(
                    label: primaryLabel,
                    icon: primaryIcon,
                    onTap: onPrimary,
                  ),
                ],
        ),
      ],
    );
  }
}

/// Dark blue `Esperando validación...` card (1550:4454).
class _ValidatingCard extends StatelessWidget {
  const _ValidatingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      height: 226,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.validationCardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.brandPurple, width: 2.5),
        boxShadow: const [
          BoxShadow(color: AppColors.inkNavy, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const PinkValidationSpinner(),
          const SizedBox(height: 12),
          Text(
            'Esperando validación...',
            textAlign: TextAlign.center,
            style: AppTypography.headingMedium(
              color: AppColors.surfaceWhite,
              fontSize: 19,
            ),
          ),
          const SizedBox(height: 6),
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
    );
  }
}

/// `Escribe en el Tablero` (1551:6621): physical whiteboard prompt.
class _WhiteboardView extends StatelessWidget {
  const _WhiteboardView({
    required this.caregiverName,
    required this.retryNotice,
    required this.onValidate,
  });

  final String caregiverName;
  final String? retryNotice;
  final VoidCallback? onValidate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const StepTitle('Escribe en el Tablero', fontSize: 30),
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
          onTap: onValidate,
        ),
      ],
    );
  }
}
