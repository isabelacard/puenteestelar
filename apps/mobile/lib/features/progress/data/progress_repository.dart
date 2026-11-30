import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';

class ProgressException implements Exception {
  const ProgressException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class PlanetProgressDto {
  const PlanetProgressDto({
    required this.id,
    required this.unlocked,
    required this.completedLevels,
    required this.completedCount,
    required this.totalLevels,
  });

  final String id;
  final bool unlocked;
  final List<int> completedLevels;
  final int completedCount;
  final int totalLevels;

  factory PlanetProgressDto.fromJson(Map<String, dynamic> json) {
    final rawLevels = (json['completedLevels'] as List?) ?? const [];
    return PlanetProgressDto(
      id: (json['id'] as String?) ?? '',
      unlocked: (json['unlocked'] as bool?) ?? false,
      completedLevels: rawLevels.map((e) => (e as num).toInt()).toList(),
      completedCount: ((json['completedCount'] as num?) ?? 0).toInt(),
      totalLevels: ((json['totalLevels'] as num?) ?? 5).toInt(),
    );
  }
}

class BadgeProgressDto {
  const BadgeProgressDto({
    required this.id,
    required this.earned,
    required this.progress,
    required this.target,
    this.unlockedAt,
  });

  final String id;
  final bool earned;
  final int progress;
  final int target;
  final String? unlockedAt;

  factory BadgeProgressDto.fromJson(Map<String, dynamic> json) {
    return BadgeProgressDto(
      id: (json['id'] as String?) ?? '',
      earned: (json['earned'] as bool?) ?? false,
      progress: ((json['progress'] as num?) ?? 0).toInt(),
      target: ((json['target'] as num?) ?? 1).toInt(),
      unlockedAt: json['unlockedAt'] as String?,
    );
  }
}

class ProgressStatsDto {
  const ProgressStatsDto({
    this.totalCompletedLevels = 0,
    this.completedPlanetsCount = 0,
    this.reviewLscCorrect = 0,
    this.reviewSpanishCorrect = 0,
    this.consecutiveNoHintsLevels = 0,
    this.maxConsecutiveNoHintsLevels = 0,
    this.maxWordCorrectionsInLevel = 0,
  });

  final int totalCompletedLevels;
  final int completedPlanetsCount;
  final int reviewLscCorrect;
  final int reviewSpanishCorrect;
  final int consecutiveNoHintsLevels;
  final int maxConsecutiveNoHintsLevels;
  final int maxWordCorrectionsInLevel;

  factory ProgressStatsDto.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ProgressStatsDto();
    return ProgressStatsDto(
      totalCompletedLevels:
          ((json['totalCompletedLevels'] as num?) ?? 0).toInt(),
      completedPlanetsCount:
          ((json['completedPlanetsCount'] as num?) ?? 0).toInt(),
      reviewLscCorrect: ((json['reviewLscCorrect'] as num?) ?? 0).toInt(),
      reviewSpanishCorrect:
          ((json['reviewSpanishCorrect'] as num?) ?? 0).toInt(),
      consecutiveNoHintsLevels:
          ((json['consecutiveNoHintsLevels'] as num?) ?? 0).toInt(),
      maxConsecutiveNoHintsLevels:
          ((json['maxConsecutiveNoHintsLevels'] as num?) ?? 0).toInt(),
      maxWordCorrectionsInLevel:
          ((json['maxWordCorrectionsInLevel'] as num?) ?? 0).toInt(),
    );
  }
}

class ProgressSnapshotDto {
  const ProgressSnapshotDto({
    required this.streakDays,
    required this.activityDates,
    required this.reviewUnlocked,
    required this.planets,
    required this.stats,
    required this.badges,
  });

  final int streakDays;
  final List<String> activityDates;
  final bool reviewUnlocked;
  final List<PlanetProgressDto> planets;
  final ProgressStatsDto stats;
  final List<BadgeProgressDto> badges;

  factory ProgressSnapshotDto.fromJson(Map<String, dynamic> json) {
    final rawDates = (json['activityDates'] as List?) ?? const [];
    final rawPlanets = (json['planets'] as List?) ?? const [];
    final rawBadges = (json['badges'] as List?) ?? const [];

    return ProgressSnapshotDto(
      streakDays: ((json['streakDays'] as num?) ?? 0).toInt(),
      activityDates: rawDates.map((e) => e.toString()).toList(),
      reviewUnlocked: (json['reviewUnlocked'] as bool?) ?? false,
      planets: rawPlanets
          .whereType<Map>()
          .map((e) => PlanetProgressDto.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      stats: ProgressStatsDto.fromJson(
        json['stats'] is Map
            ? Map<String, dynamic>.from(json['stats'] as Map)
            : null,
      ),
      badges: rawBadges
          .whereType<Map>()
          .map((e) => BadgeProgressDto.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class AvatarRewardDto {
  const AvatarRewardDto({
    required this.slot,
    required this.index,
    required this.label,
  });

  final String slot;
  final int index;
  final String label;

  factory AvatarRewardDto.fromJson(Map<String, dynamic> json) {
    return AvatarRewardDto(
      slot: (json['slot'] as String?) ?? '',
      index: ((json['index'] as num?) ?? 0).toInt(),
      label: (json['label'] as String?) ?? '',
    );
  }
}

class ProgressMutationResultDto {
  const ProgressMutationResultDto({
    required this.progress,
    required this.newlyUnlockedBadges,
    this.newlyUnlockedRewards = const [],
  });

  final ProgressSnapshotDto progress;
  final List<String> newlyUnlockedBadges;
  final List<AvatarRewardDto> newlyUnlockedRewards;

  factory ProgressMutationResultDto.fromJson(Map<String, dynamic> json) {
    final rawUnlocked = (json['newlyUnlockedBadges'] as List?) ?? const [];
    final rawRewards = (json['newlyUnlockedRewards'] as List?) ?? const [];
    final progressMap = json['progress'] is Map
        ? Map<String, dynamic>.from(json['progress'] as Map)
        : const <String, dynamic>{};
    return ProgressMutationResultDto(
      progress: ProgressSnapshotDto.fromJson(progressMap),
      newlyUnlockedBadges: rawUnlocked.map((e) => e.toString()).toList(),
      newlyUnlockedRewards: rawRewards
          .whereType<Map>()
          .map((e) => AvatarRewardDto.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class ProgressRepository {
  ProgressRepository(this._dio);

  final Dio _dio;

  Future<ProgressSnapshotDto> getProgress({required String today}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/progress',
        queryParameters: {'today': today},
      );
      final progressJson = Map<String, dynamic>.from(
        (response.data?['progress'] as Map?) ?? const {},
      );
      return ProgressSnapshotDto.fromJson(progressJson);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<ProgressMutationResultDto> completeLevel({
    required String planetId,
    required int levelNumber,
    bool usedHints = false,
    int correctedWordsCount = 0,
    required String activityDate,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/progress/level-complete',
        data: {
          'planetId': planetId,
          'levelNumber': levelNumber,
          'usedHints': usedHints,
          'correctedWordsCount': correctedWordsCount,
          'activityDate': activityDate,
        },
      );
      return ProgressMutationResultDto.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<ProgressMutationResultDto> recordReviewSession({
    int lscCorrectDelta = 0,
    int spanishCorrectDelta = 0,
    int correctedWordsCount = 0,
    required String activityDate,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/progress/review-session',
        data: {
          'lscCorrectDelta': lscCorrectDelta,
          'spanishCorrectDelta': spanishCorrectDelta,
          'correctedWordsCount': correctedWordsCount,
          'activityDate': activityDate,
        },
      );
      return ProgressMutationResultDto.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ProgressException _mapError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map && data['error'] is String) {
      return ProgressException(data['error'] as String, statusCode: status);
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const ProgressException(
        'No pudimos sincronizar tu progreso con el servidor.',
      );
    }
    return ProgressException(
      'Ocurrió un error al actualizar tu progreso.',
      statusCode: status,
    );
  }
}

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(ref.watch(dioProvider));
});
