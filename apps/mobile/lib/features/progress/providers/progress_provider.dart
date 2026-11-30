import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/progress_repository.dart';

String localTodayIsoDate([DateTime? now]) {
  final dt = now ?? DateTime.now();
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class ProgressState {
  const ProgressState({
    required this.isLoading,
    required this.hasLoaded,
    required this.streakDays,
    required this.activityDates,
    required this.reviewUnlocked,
    required this.completedLevelsByPlanet,
    required this.stats,
    required this.badgeProgressById,
    this.errorMessage,
  });

  final bool isLoading;
  final bool hasLoaded;
  final int streakDays;
  final List<String> activityDates;
  final bool reviewUnlocked;
  final Map<String, List<int>> completedLevelsByPlanet;
  final ProgressStatsDto stats;
  final Map<String, BadgeProgressDto> badgeProgressById;
  final String? errorMessage;

  factory ProgressState.empty() => const ProgressState(
        isLoading: false,
        hasLoaded: false,
        streakDays: 0,
        activityDates: <String>[],
        reviewUnlocked: false,
        completedLevelsByPlanet: <String, List<int>>{},
        stats: ProgressStatsDto(),
        badgeProgressById: <String, BadgeProgressDto>{},
      );

  factory ProgressState.fromSnapshot(ProgressSnapshotDto snapshot) {
    final planetMap = <String, List<int>>{};
    for (final planet in snapshot.planets) {
      planetMap[planet.id] = List<int>.unmodifiable(planet.completedLevels);
    }
    final badgeMap = <String, BadgeProgressDto>{};
    for (final badge in snapshot.badges) {
      badgeMap[badge.id] = badge;
    }

    return ProgressState(
      isLoading: false,
      hasLoaded: true,
      streakDays: snapshot.streakDays,
      activityDates: List<String>.unmodifiable(snapshot.activityDates),
      reviewUnlocked: snapshot.reviewUnlocked,
      completedLevelsByPlanet: Map<String, List<int>>.unmodifiable(planetMap),
      stats: snapshot.stats,
      badgeProgressById: Map<String, BadgeProgressDto>.unmodifiable(badgeMap),
    );
  }

  List<int> completedLevelsFor(String planetId) =>
      completedLevelsByPlanet[planetId] ?? const <int>[];

  BadgeProgressDto? badgeProgress(String badgeId) => badgeProgressById[badgeId];

  ProgressState copyWith({
    bool? isLoading,
    bool? hasLoaded,
    int? streakDays,
    List<String>? activityDates,
    bool? reviewUnlocked,
    Map<String, List<int>>? completedLevelsByPlanet,
    ProgressStatsDto? stats,
    Map<String, BadgeProgressDto>? badgeProgressById,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProgressState(
      isLoading: isLoading ?? this.isLoading,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      streakDays: streakDays ?? this.streakDays,
      activityDates: activityDates ?? this.activityDates,
      reviewUnlocked: reviewUnlocked ?? this.reviewUnlocked,
      completedLevelsByPlanet:
          completedLevelsByPlanet ?? this.completedLevelsByPlanet,
      stats: stats ?? this.stats,
      badgeProgressById: badgeProgressById ?? this.badgeProgressById,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class LevelCompletionOutcome {
  const LevelCompletionOutcome({
    this.newlyUnlockedBadges = const [],
    this.newlyUnlockedRewards = const [],
    this.errorMessage,
  });

  final List<String> newlyUnlockedBadges;
  final List<AvatarRewardDto> newlyUnlockedRewards;
  final String? errorMessage;
}

class ProgressNotifier extends Notifier<ProgressState> {
  @override
  ProgressState build() => ProgressState.empty();

  Future<void> loadFromServer() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final snapshot = await ref
          .read(progressRepositoryProvider)
          .getProgress(today: localTodayIsoDate());
      state = ProgressState.fromSnapshot(snapshot);
    } on ProgressException catch (e) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
      );
    }
  }

  void reset() {
    state = ProgressState.empty();
  }

  Future<LevelCompletionOutcome> recordLevelCompletion({
    required String planetId,
    required int levelNumber,
    bool usedHints = false,
    int correctedWordsCount = 0,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await ref.read(progressRepositoryProvider).completeLevel(
            planetId: planetId,
            levelNumber: levelNumber,
            usedHints: usedHints,
            correctedWordsCount: correctedWordsCount,
            activityDate: localTodayIsoDate(),
          );
      state = ProgressState.fromSnapshot(result.progress);
      return LevelCompletionOutcome(
        newlyUnlockedBadges: result.newlyUnlockedBadges,
        newlyUnlockedRewards: result.newlyUnlockedRewards,
      );
    } on ProgressException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return LevelCompletionOutcome(errorMessage: e.message);
    }
  }

  Future<LevelCompletionOutcome> recordReviewSession({
    int lscCorrectDelta = 0,
    int spanishCorrectDelta = 0,
    int correctedWordsCount = 0,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result =
          await ref.read(progressRepositoryProvider).recordReviewSession(
                lscCorrectDelta: lscCorrectDelta,
                spanishCorrectDelta: spanishCorrectDelta,
                correctedWordsCount: correctedWordsCount,
                activityDate: localTodayIsoDate(),
              );
      state = ProgressState.fromSnapshot(result.progress);
      return LevelCompletionOutcome(
        newlyUnlockedBadges: result.newlyUnlockedBadges,
        newlyUnlockedRewards: result.newlyUnlockedRewards,
      );
    } on ProgressException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return LevelCompletionOutcome(errorMessage: e.message);
    }
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressState>(
  ProgressNotifier.new,
);
