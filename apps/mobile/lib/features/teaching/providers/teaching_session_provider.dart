import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../progress/data/progress_repository.dart';
import '../../progress/providers/progress_provider.dart';
import '../data/box_hardware_service.dart';
import '../domain/word_catalog.dart';

enum TeachingStep {
  caregiverIntro, // Cuidador 1 (1256:6050)
  caregiverSpell, // Cuidador 2 & 3 (1324:5968, 1340:5333)
  caregiverSpellError, // Error (1331:5439)
  caregiverSpellSuccess, // Acierto (1340:5635)
  caregiverSignWatch, // Cuidador 4 (1340:5784)
  caregiverSignValidating, // Cuidador 5 (1351:5930)
  caregiverSignApproved, // Cuidador 6 (1351:6667)
  childTurnHandoff, // Niño 1 (1351:9146)
  childSpell, // Niño 2 (1351:9325)
  childSpellError, // Error (1331:5439)
  childSpellSuccess, // Niño 3 (1351:9773)
  childWhiteboard, // Niño 4 (1359:9964)
  childWhiteboardValidating, // Niño 5 (1359:10125)
  childWhiteboardApproved, // Niño 6 (1399:11431)
  levelComplete, // Final summary after word 5
}

class TeachingSessionState {
  const TeachingSessionState({
    required this.planetId,
    required this.planetName,
    required this.levelNumber,
    required this.levelTitle,
    required this.words,
    required this.wordIndex,
    required this.step,
    required this.enteredLetters,
    this.wrongIndices = const <int>{},
    this.hadErrorOnCurrentWord = false,
    this.countedCorrectionForCurrentWord = false,
    this.correctedWordsCount = 0,
    this.usedHints = false,
    this.hintRevealedForCurrentWord = false,
    this.isSlowMode = false,
    this.replayNonce = 0,
    this.isPaused = false,
    this.retryNotice,
    this.isSavingProgress = false,
    this.saveErrorMessage,
    this.unlockedBadges = const [],
    this.unlockedRewards = const [],
  });

  factory TeachingSessionState.initial() {
    final level = WordCatalog.levelFor('familia', 1);
    final firstWord = level.words.first;
    return TeachingSessionState(
      planetId: 'familia',
      planetName: 'Planeta Hogar',
      levelNumber: 1,
      levelTitle: level.title,
      words: level.words,
      wordIndex: 0,
      step: TeachingStep.caregiverIntro,
      enteredLetters: List<String?>.filled(firstWord.letters.length, null),
    );
  }

  final String planetId;
  final String planetName;
  final int levelNumber;
  final String levelTitle;
  final List<WordEntry> words;
  final int wordIndex;
  final TeachingStep step;
  final List<String?> enteredLetters;
  final Set<int> wrongIndices;
  final bool hadErrorOnCurrentWord;
  final bool countedCorrectionForCurrentWord;
  final int correctedWordsCount;
  final bool usedHints;
  final bool hintRevealedForCurrentWord;
  final bool isSlowMode;
  final int replayNonce;
  final bool isPaused;
  final String? retryNotice;
  final bool isSavingProgress;
  final String? saveErrorMessage;
  final List<String> unlockedBadges;
  final List<AvatarRewardDto> unlockedRewards;

  WordEntry get currentWord => words[wordIndex.clamp(0, words.length - 1)];

  bool get isChildTurn => switch (step) {
        TeachingStep.childTurnHandoff ||
        TeachingStep.childSpell ||
        TeachingStep.childSpellError ||
        TeachingStep.childSpellSuccess ||
        TeachingStep.childWhiteboard ||
        TeachingStep.childWhiteboardValidating ||
        TeachingStep.childWhiteboardApproved =>
          true,
        _ => false,
      };

  /// Steady LED mode on the box for this stage. The box only accepts its
  /// BIEN/MAL buttons in 'VALIDAR'.
  String get hardwareMode {
    if (isPaused) return '0';
    return switch (step) {
      TeachingStep.caregiverIntro ||
      TeachingStep.caregiverSpell ||
      TeachingStep.caregiverSpellError ||
      TeachingStep.caregiverSpellSuccess =>
        'SLOT:1',
      TeachingStep.childSpell ||
      TeachingStep.childSpellError ||
      TeachingStep.childSpellSuccess =>
        'SLOT:2',
      TeachingStep.caregiverSignValidating ||
      TeachingStep.childWhiteboardValidating =>
        'VALIDAR',
      _ => '0',
    };
  }

  TeachingSessionState copyWith({
    String? planetId,
    String? planetName,
    int? levelNumber,
    String? levelTitle,
    List<WordEntry>? words,
    int? wordIndex,
    TeachingStep? step,
    List<String?>? enteredLetters,
    Set<int>? wrongIndices,
    bool? hadErrorOnCurrentWord,
    bool? countedCorrectionForCurrentWord,
    int? correctedWordsCount,
    bool? usedHints,
    bool? hintRevealedForCurrentWord,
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
    return TeachingSessionState(
      planetId: planetId ?? this.planetId,
      planetName: planetName ?? this.planetName,
      levelNumber: levelNumber ?? this.levelNumber,
      levelTitle: levelTitle ?? this.levelTitle,
      words: words ?? this.words,
      wordIndex: wordIndex ?? this.wordIndex,
      step: step ?? this.step,
      enteredLetters: enteredLetters ?? this.enteredLetters,
      wrongIndices: wrongIndices ?? this.wrongIndices,
      hadErrorOnCurrentWord:
          hadErrorOnCurrentWord ?? this.hadErrorOnCurrentWord,
      countedCorrectionForCurrentWord: countedCorrectionForCurrentWord ??
          this.countedCorrectionForCurrentWord,
      correctedWordsCount: correctedWordsCount ?? this.correctedWordsCount,
      usedHints: usedHints ?? this.usedHints,
      hintRevealedForCurrentWord:
          hintRevealedForCurrentWord ?? this.hintRevealedForCurrentWord,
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

class TeachingSessionNotifier extends Notifier<TeachingSessionState> {
  StreamSubscription<BoxHardwareEvent>? _hwSub;
  Timer? _wrongClearTimer;
  bool _hwActive = false;

  @override
  TeachingSessionState build() {
    // Single place that keeps the box LEDs and phone validation haptics
    // in sync with the real stage.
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
      _wrongClearTimer?.cancel();
    });
    return TeachingSessionState.initial();
  }

  void startSession({
    required String planetId,
    required int levelNumber,
  }) {
    final planet = WordCatalog.planetById(planetId);
    final level = WordCatalog.levelFor(planet.id, levelNumber);
    final firstWord = level.words.first;

    _wrongClearTimer?.cancel();
    _hwActive = true;
    state = TeachingSessionState(
      planetId: planet.id,
      planetName: planet.name,
      levelNumber: level.number,
      levelTitle: level.title,
      words: level.words,
      wordIndex: 0,
      step: TeachingStep.caregiverIntro,
      enteredLetters: List<String?>.filled(firstWord.letters.length, null),
    );

    _ensureHardwareSubscription();
    final hw = ref.read(boxHardwareProvider.notifier);
    hw.connect();
  }

  void _ensureHardwareSubscription() {
    _hwSub?.cancel();
    final hw = ref.read(boxHardwareProvider.notifier);
    _hwSub = hw.events.listen((event) {
      if (state.isPaused) return;
      switch (event) {
        case BoxNfcCardEvent(:final char, :final deck):
          scanLetter(char, deck: deck);
        case BoxButtonEvent(:final approved):
          handleValidationResult(approved);
        case BoxReadyEvent():
        case BoxSlotEvent():
        case BoxPongEvent():
          break;
      }
    });
  }

  void enterSpellingFromIntro() {
    if (state.step != TeachingStep.caregiverIntro) return;
    state = state.copyWith(
      step: TeachingStep.caregiverSpell,
      clearRetryNotice: true,
    );
  }

  void scanLetter(String rawChar, {String? deck}) {
    final letter = WordCatalog.canonicalSpanishChar(rawChar);
    if (letter.isEmpty) return;

    var currentStep = state.step;
    if (currentStep == TeachingStep.caregiverIntro && deck != 'ABC') {
      currentStep = TeachingStep.caregiverSpell;
      state = state.copyWith(step: currentStep, clearRetryNotice: true);
    }

    if (currentStep == TeachingStep.caregiverSpell && deck == 'ABC') return;
    if (currentStep == TeachingStep.childSpell && deck == 'DT') return;
    if (currentStep != TeachingStep.caregiverSpell &&
        currentStep != TeachingStep.childSpell) {
      return;
    }

    // Wrong letters stay visible (pink + ✕) until a new card replaces them,
    // so the next scan fills the first empty OR wrong slot, in order.
    final nextLetters = List<String?>.from(state.enteredLetters);
    final nextWrong = Set<int>.from(state.wrongIndices);
    var targetIdx = -1;
    for (int i = 0; i < nextLetters.length; i++) {
      if (nextLetters[i] == null || nextWrong.contains(i)) {
        targetIdx = i;
        break;
      }
    }
    if (targetIdx == -1) return;

    nextLetters[targetIdx] = letter;
    nextWrong.remove(targetIdx);
    state = state.copyWith(
      enteredLetters: nextLetters,
      wrongIndices: nextWrong,
      clearRetryNotice: true,
    );

    // Evaluate automatically once all slots are filled and no wrong ones remain.
    if (!nextLetters.contains(null) && nextWrong.isEmpty) {
      _evaluateSpelling(nextLetters, isChild: currentStep == TeachingStep.childSpell);
    }
  }

  void _evaluateSpelling(List<String?> letters, {required bool isChild}) {
    final target = state.currentWord.letters;
    final wrong = <int>{};
    for (int i = 0; i < target.length; i++) {
      final candidate = i < letters.length ? (letters[i] ?? '') : '';
      if (!WordCatalog.matchesTargetLetter(candidate, target[i])) {
        wrong.add(i);
      }
    }

    final hw = ref.read(boxHardwareProvider.notifier);
    if (wrong.isNotEmpty) {
      hw.triggerError();
      state = state.copyWith(
        wrongIndices: wrong,
        hadErrorOnCurrentWord: true,
        step: isChild
            ? TeachingStep.childSpellError
            : TeachingStep.caregiverSpellError,
      );
      return;
    }

    hw.triggerOk();
    var correctedCount = state.correctedWordsCount;
    var countedCurrent = state.countedCorrectionForCurrentWord;
    if (state.hadErrorOnCurrentWord && !countedCurrent) {
      correctedCount += 1;
      countedCurrent = true;
    }

    state = state.copyWith(
      wrongIndices: const <int>{},
      correctedWordsCount: correctedCount,
      countedCorrectionForCurrentWord: countedCurrent,
      step: isChild
          ? TeachingStep.childSpellSuccess
          : TeachingStep.caregiverSpellSuccess,
    );
  }

  void dismissSpellingError() {
    if (state.step != TeachingStep.caregiverSpellError &&
        state.step != TeachingStep.childSpellError) {
      return;
    }
    // Wrong letters blink in pink (Figma `1382:5228`) and fade out after
    // [wrongLetterFeedbackDuration]; the slot UI runs the matching animation.
    state = state.copyWith(
      step: state.step == TeachingStep.childSpellError
          ? TeachingStep.childSpell
          : TeachingStep.caregiverSpell,
    );
    _wrongClearTimer?.cancel();
    _wrongClearTimer = Timer(wrongLetterFeedbackDuration, _clearWrongLetters);
  }

  static const wrongLetterFeedbackDuration = Duration(seconds: 5);

  void _clearWrongLetters() {
    _wrongClearTimer = null;
    if (state.wrongIndices.isEmpty) return;
    final nextLetters = List<String?>.from(state.enteredLetters);
    for (final idx in state.wrongIndices) {
      if (idx >= 0 && idx < nextLetters.length) nextLetters[idx] = null;
    }
    state = state.copyWith(
      enteredLetters: nextLetters,
      wrongIndices: const <int>{},
    );
  }

  void clearSlotAt(int index) {
    if (state.step != TeachingStep.caregiverSpell &&
        state.step != TeachingStep.childSpell) {
      return;
    }
    if (index < 0 || index >= state.enteredLetters.length) return;
    final nextLetters = List<String?>.from(state.enteredLetters);
    nextLetters[index] = null;
    state = state.copyWith(
      enteredLetters: nextLetters,
      wrongIndices: Set<int>.from(state.wrongIndices)..remove(index),
    );
  }

  void removeLastLetter() {
    if (state.step != TeachingStep.caregiverSpell &&
        state.step != TeachingStep.childSpell) {
      return;
    }
    final nextLetters = List<String?>.from(state.enteredLetters);
    for (int i = nextLetters.length - 1; i >= 0; i--) {
      if (nextLetters[i] != null) {
        nextLetters[i] = null;
        state = state.copyWith(
          enteredLetters: nextLetters,
          wrongIndices: Set<int>.from(state.wrongIndices)..remove(i),
        );
        return;
      }
    }
  }

  void proceedAfterCaregiverSpellSuccess() {
    if (state.step != TeachingStep.caregiverSpellSuccess) return;
    state = state.copyWith(
      step: TeachingStep.caregiverSignWatch,
      isSlowMode: false,
      clearRetryNotice: true,
    );
  }

  void toggleSlowMode() {
    state = state.copyWith(isSlowMode: !state.isSlowMode);
  }

  void requestReplay() {
    state = state.copyWith(replayNonce: state.replayNonce + 1);
  }

  void startCaregiverSignValidation() {
    if (state.step != TeachingStep.caregiverSignWatch) return;
    state = state.copyWith(
      step: TeachingStep.caregiverSignValidating,
      clearRetryNotice: true,
    );
  }

  void startChildWhiteboardValidation() {
    if (state.step != TeachingStep.childWhiteboard) return;
    state = state.copyWith(
      step: TeachingStep.childWhiteboardValidating,
      clearRetryNotice: true,
    );
  }

  void handleValidationResult(bool approved) {
    final validating = state.step == TeachingStep.caregiverSignValidating ||
        state.step == TeachingStep.childWhiteboardValidating;
    if (!validating) return;
    final hw = ref.read(boxHardwareProvider.notifier);
    approved ? hw.triggerOk() : hw.triggerError();

    if (state.step == TeachingStep.caregiverSignValidating) {
      if (approved) {
        state = state.copyWith(
          step: TeachingStep.caregiverSignApproved,
          clearRetryNotice: true,
        );
        AppHaptics.validationApproved();
      } else {
        state = state.copyWith(
          step: TeachingStep.caregiverSignWatch,
          retryNotice: 'Intenta realizar la seña nuevamente.',
        );
        AppHaptics.validationRejected();
      }
      return;
    }

    if (state.step == TeachingStep.childWhiteboardValidating) {
      if (approved) {
        state = state.copyWith(
          step: TeachingStep.childWhiteboardApproved,
          clearRetryNotice: true,
        );
        AppHaptics.validationApproved();
      } else {
        state = state.copyWith(
          step: TeachingStep.childWhiteboard,
          retryNotice: 'Revisa la palabra en el tablero e inténtalo de nuevo.',
        );
        AppHaptics.validationRejected();
      }
    }
  }

  void proceedAfterCaregiverSignApproved() {
    if (state.step != TeachingStep.caregiverSignApproved) return;
    state = state.copyWith(
      step: TeachingStep.childTurnHandoff,
      clearRetryNotice: true,
    );
  }

  void startChildSpelling() {
    if (state.step != TeachingStep.childTurnHandoff) return;
    final len = state.currentWord.letters.length;
    state = state.copyWith(
      step: TeachingStep.childSpell,
      enteredLetters: List<String?>.filled(len, null),
      wrongIndices: const <int>{},
      hadErrorOnCurrentWord: false,
      countedCorrectionForCurrentWord: false,
      clearRetryNotice: true,
    );
  }

  void proceedAfterChildSpellSuccess() {
    if (state.step != TeachingStep.childSpellSuccess) return;
    state = state.copyWith(
      step: TeachingStep.childWhiteboard,
      clearRetryNotice: true,
    );
  }

  Future<void> proceedAfterChildWhiteboardApproved() async {
    if (state.step != TeachingStep.childWhiteboardApproved) return;

    if (state.wordIndex < state.words.length - 1) {
      final nextIdx = state.wordIndex + 1;
      final nextWord = state.words[nextIdx];
      state = state.copyWith(
        wordIndex: nextIdx,
        step: TeachingStep.caregiverIntro,
        enteredLetters: List<String?>.filled(nextWord.letters.length, null),
        wrongIndices: const <int>{},
        hadErrorOnCurrentWord: false,
        countedCorrectionForCurrentWord: false,
        hintRevealedForCurrentWord: false,
        isSlowMode: false,
        clearRetryNotice: true,
      );
      return;
    }

    await _completeLevel();
  }

  Future<void> _completeLevel() async {
    ref.read(boxHardwareProvider.notifier).triggerVictory();
    state = state.copyWith(
      step: TeachingStep.levelComplete,
      isSavingProgress: true,
      clearSaveError: true,
    );

    final outcome =
        await ref.read(progressProvider.notifier).recordLevelCompletion(
              planetId: state.planetId,
              levelNumber: state.levelNumber,
              usedHints: state.usedHints,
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
    await _completeLevel();
  }

  void revealWordHint() {
    state = state.copyWith(
      usedHints: true,
      hintRevealedForCurrentWord: true,
    );
  }

  void setPaused(bool paused) {
    if (state.isPaused == paused) return;
    state = state.copyWith(isPaused: paused);
  }

  void endSession() {
    AppHaptics.stopValidationLoop();
    _wrongClearTimer?.cancel();
    _hwSub?.cancel();
    _hwSub = null;
    _hwActive = false;
    final hw = ref.read(boxHardwareProvider.notifier);
    hw.setMode('0');
    hw.stopHeartbeat();
  }
}

final teachingSessionProvider =
    NotifierProvider<TeachingSessionNotifier, TeachingSessionState>(
  TeachingSessionNotifier.new,
);
