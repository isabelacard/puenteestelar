import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../progress/data/progress_repository.dart';
import '../../progress/providers/progress_provider.dart';
import '../../teaching/data/box_hardware_service.dart';
import '../../teaching/domain/word_catalog.dart';

/// Modo Repaso: no NFC spelling, only recall. The caregiver signs the word
/// from its picture; the child reads the sign and writes it on the board.
enum ReviewStep {
  caregiverObserveImage, // Repaso cuidador 3 (1530:6454)
  caregiverImitateSign, // Repaso cuidador 4 (1530:6556)
  caregiverValidating, // 1550:4454
  caregiverApproved, // 1551:4815
  childHandoff, // 1551:8263
  childObserveSign, // turno niño 2 (1551:6520)
  childWhiteboard, // 1551:6621
  childValidating, // 1551:8429
  childApproved, // turno niño 5 (1550:4835)
  complete, // 1551:8742 → 1563:9627 → 1563:10030
}

class ReviewSessionState {
  const ReviewSessionState({
    required this.planetId,
    required this.planetName,
    required this.levelNumber,
    required this.levelTitle,
    required this.words,
    required this.wordIndex,
    required this.step,
    this.hintRevealed = false,
    this.hadRejectOnCurrentWord = false,
    this.lscCorrect = 0,
    this.spanishCorrect = 0,
    this.correctedWordsCount = 0,
    this.isSlowMode = false,
    this.replayNonce = 0,
    this.isPaused = false,
    this.retryNotice,
    this.isSavingProgress = false,
    this.saveErrorMessage,
    this.unlockedBadges = const [],
    this.unlockedRewards = const [],
  });

  factory ReviewSessionState.initial() {
    final level = WordCatalog.levelFor('familia', 1);
    return ReviewSessionState(
      planetId: 'familia',
      planetName: 'Planeta Hogar',
      levelNumber: 1,
      levelTitle: level.title,
      words: level.words,
      wordIndex: 0,
      step: ReviewStep.caregiverObserveImage,
    );
  }

  final String planetId;
  final String planetName;
  final int levelNumber;
  final String levelTitle;
  final List<WordEntry> words;
  final int wordIndex;
  final ReviewStep step;
  final bool hintRevealed;
  final bool hadRejectOnCurrentWord;
  final int lscCorrect;
  final int spanishCorrect;
  final int correctedWordsCount;
  final bool isSlowMode;
  final int replayNonce;
  final bool isPaused;
  final String? retryNotice;
  final bool isSavingProgress;
  final String? saveErrorMessage;
  final List<String> unlockedBadges;
  final List<AvatarRewardDto> unlockedRewards;

  WordEntry get currentWord => words[wordIndex.clamp(0, words.length - 1)];

  bool get isLastWord => wordIndex >= words.length - 1;

  bool get isChildTurn => switch (step) {
        ReviewStep.childObserveSign ||
        ReviewStep.childWhiteboard ||
        ReviewStep.childValidating ||
        ReviewStep.childApproved =>
          true,
        _ => false,
      };

  /// Steady LED mode on the box: buttons armed only while validating.
  String get hardwareMode {
    if (isPaused) return '0';
    return switch (step) {
      ReviewStep.caregiverValidating || ReviewStep.childValidating => 'VALIDAR',
      _ => '0',
    };
  }

  ReviewSessionState copyWith({
    List<WordEntry>? words,
    int? wordIndex,
    ReviewStep? step,
    bool? hintRevealed,
    bool? hadRejectOnCurrentWord,
    int? lscCorrect,
    int? spanishCorrect,
    int? correctedWordsCount,
    bool? isSlowMode,
    int? replayNonce,
    bool? isPaused,
    String? retryNotice,
    bool clearRetryNotice = false,
    bool? isSavingProgress,
    String? saveErrorMessage,
    bool clearSaveError = false,
    List<String>? unlockedBadges,
    List<AvatarRewardDto>? unlockedRewards,
  }) {
    return ReviewSessionState(
      planetId: planetId,
      planetName: planetName,
      levelNumber: levelNumber,
      levelTitle: levelTitle,
      words: words ?? this.words,
      wordIndex: wordIndex ?? this.wordIndex,
      step: step ?? this.step,
      hintRevealed: hintRevealed ?? this.hintRevealed,
      hadRejectOnCurrentWord:
          hadRejectOnCurrentWord ?? this.hadRejectOnCurrentWord,
      lscCorrect: lscCorrect ?? this.lscCorrect,
      spanishCorrect: spanishCorrect ?? this.spanishCorrect,
      correctedWordsCount: correctedWordsCount ?? this.correctedWordsCount,
      isSlowMode: isSlowMode ?? this.isSlowMode,
      replayNonce: replayNonce ?? this.replayNonce,
      isPaused: isPaused ?? this.isPaused,
      retryNotice:
          clearRetryNotice ? null : (retryNotice ?? this.retryNotice),
      isSavingProgress: isSavingProgress ?? this.isSavingProgress,
      saveErrorMessage: clearSaveError
          ? null
          : (saveErrorMessage ?? this.saveErrorMessage),
      unlockedBadges: unlockedBadges ?? this.unlockedBadges,
      unlockedRewards: unlockedRewards ?? this.unlockedRewards,
    );
  }
}

class ReviewSessionNotifier extends Notifier<ReviewSessionState> {
  StreamSubscription<BoxHardwareEvent>? _hwSub;
  bool _hwActive = false;

  @override
  ReviewSessionState build() {
    listenSelf((prev, next) {
      if (!_hwActive) return;
      ref.read(boxHardwareProvider.notifier).setMode(next.hardwareMode);
      if (next.hardwareMode == 'VALIDAR') {
        AppHaptics.startValidationLoop();
      } else if (prev?.hardwareMode == 'VALIDAR') {
        AppHaptics.stopValidationLoop();
      }
    });
    ref.onDispose(() {
      AppHaptics.stopValidationLoop();
      _hwSub?.cancel();
      _hwSub = null;
    });
    return ReviewSessionState.initial();
  }

  void startSession({required String planetId, required int levelNumber}) {
    final planet = WordCatalog.planetById(planetId);
    final level = WordCatalog.levelFor(planet.id, levelNumber);
    final words = List<WordEntry>.from(level.words)..shuffle(math.Random());

    _hwActive = true;
    state = ReviewSessionState(
      planetId: planet.id,
      planetName: planet.name,
      levelNumber: level.number,
      levelTitle: level.title,
      words: words,
      wordIndex: 0,
      step: ReviewStep.caregiverObserveImage,
    );

    // Review never reads NFC cards: only the box's BIEN/MAL buttons matter.
    _hwSub?.cancel();
    final hw = ref.read(boxHardwareProvider.notifier);
    _hwSub = hw.events.listen((event) {
      if (state.isPaused) return;
      switch (event) {
        case BoxButtonEvent(:final approved):
          handleValidationResult(approved);
        case BoxReadyEvent():
        case BoxNfcCardEvent():
        case BoxSlotEvent():
        case BoxPongEvent():
          break;
      }
    });
    hw.connect();
  }

  void revealHint() => state = state.copyWith(hintRevealed: true);

  void toggleSlowMode() =>
      state = state.copyWith(isSlowMode: !state.isSlowMode);

  void proceedFromObserveImage() {
    if (state.step != ReviewStep.caregiverObserveImage) return;
    state = state.copyWith(
      step: ReviewStep.caregiverImitateSign,
      isSlowMode: false,
      clearRetryNotice: true,
    );
  }

  void startCaregiverValidation() {
    if (state.step != ReviewStep.caregiverImitateSign) return;
    state = state.copyWith(
      step: ReviewStep.caregiverValidating,
      clearRetryNotice: true,
    );
  }

  void proceedFromObserveSign() {
    if (state.step != ReviewStep.childObserveSign) return;
    state = state.copyWith(
      step: ReviewStep.childWhiteboard,
      clearRetryNotice: true,
    );
  }

  void startChildValidation() {
    if (state.step != ReviewStep.childWhiteboard) return;
    state = state.copyWith(
      step: ReviewStep.childValidating,
      clearRetryNotice: true,
    );
  }

  void handleValidationResult(bool approved) {
    final hw = ref.read(boxHardwareProvider.notifier);
    switch (state.step) {
      case ReviewStep.caregiverValidating:
        if (approved) {
          hw.triggerOk();
          state = state.copyWith(
            step: ReviewStep.caregiverApproved,
            lscCorrect: state.lscCorrect + 1,
            clearRetryNotice: true,
          );
          AppHaptics.validationApproved();
        } else {
          hw.triggerError();
          state = state.copyWith(
            step: ReviewStep.caregiverImitateSign,
            hadRejectOnCurrentWord: true,
            retryNotice: 'Intenta realizar la seña nuevamente.',
          );
          AppHaptics.validationRejected();
        }
      case ReviewStep.childValidating:
        if (approved) {
          hw.triggerOk();
          state = state.copyWith(
            step: ReviewStep.childApproved,
            spanishCorrect: state.spanishCorrect + 1,
            correctedWordsCount: state.hadRejectOnCurrentWord
                ? state.correctedWordsCount + 1
                : state.correctedWordsCount,
            clearRetryNotice: true,
          );
          AppHaptics.validationApproved();
        } else {
          hw.triggerError();
          state = state.copyWith(
            step: ReviewStep.childWhiteboard,
            hadRejectOnCurrentWord: true,
            retryNotice: 'Revisa la palabra en el tablero e inténtalo de nuevo.',
          );
          AppHaptics.validationRejected();
        }
      default:
        break;
    }
  }

  void proceedAfterCaregiverApproved() {
    if (state.step != ReviewStep.caregiverApproved) return;
    state = state.copyWith(step: ReviewStep.childHandoff);
  }

  void startChildTurn() {
    if (state.step != ReviewStep.childHandoff) return;
    state = state.copyWith(
      step: ReviewStep.childObserveSign,
      isSlowMode: false,
      clearRetryNotice: true,
    );
  }

  Future<void> proceedAfterChildApproved() async {
    if (state.step != ReviewStep.childApproved) return;
    if (!state.isLastWord) {
      state = state.copyWith(
        wordIndex: state.wordIndex + 1,
        step: ReviewStep.caregiverObserveImage,
        hintRevealed: false,
        hadRejectOnCurrentWord: false,
        isSlowMode: false,
        clearRetryNotice: true,
      );
      return;
    }
    await _complete();
  }

  Future<void> _complete() async {
    ref.read(boxHardwareProvider.notifier).triggerVictory();
    state = state.copyWith(
      step: ReviewStep.complete,
      isSavingProgress: true,
      clearSaveError: true,
    );

    final outcome =
        await ref.read(progressProvider.notifier).recordReviewSession(
              lscCorrectDelta: state.lscCorrect,
              spanishCorrectDelta: state.spanishCorrect,
              correctedWordsCount: state.correctedWordsCount,
            );

    state = state.copyWith(
      isSavingProgress: false,
      saveErrorMessage: outcome.errorMessage,
      unlockedBadges: outcome.newlyUnlockedBadges,
      unlockedRewards: outcome.newlyUnlockedRewards,
    );
  }

  Future<void> retrySaveProgress() async {
    if (state.isSavingProgress) return;
    await _complete();
  }

  void setPaused(bool paused) {
    if (state.isPaused == paused) return;
    state = state.copyWith(isPaused: paused);
  }

  void endSession() {
    AppHaptics.stopValidationLoop();
    _hwSub?.cancel();
    _hwSub = null;
    _hwActive = false;
    final hw = ref.read(boxHardwareProvider.notifier);
    hw.setMode('0');
    hw.stopHeartbeat();
  }
}

final reviewSessionProvider =
    NotifierProvider<ReviewSessionNotifier, ReviewSessionState>(
  ReviewSessionNotifier.new,
);
