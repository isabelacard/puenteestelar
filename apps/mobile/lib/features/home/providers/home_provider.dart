import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../progress/providers/progress_provider.dart';
import '../../teaching/domain/word_catalog.dart';

enum GameMode { teaching, review }

enum LevelStatus { completed, current, locked }

enum DayStreakStatus { done, todayFlame, pending }

class StreakDay {
  const StreakDay({
    required this.label,
    required this.status,
  });

  final String label;
  final DayStreakStatus status;
}

class PlanetLevel {
  const PlanetLevel({
    required this.number,
    required this.title,
    required this.description,
    required this.status,
  });

  final int number;
  final String title;
  final String description;
  final LevelStatus status;
}

class PlanetModel {
  const PlanetModel({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.imageAsset,
    this.introVideoAsset,
    required this.unlocked,
    required this.completedLevels,
    required this.totalLevels,
    required this.currentLevelLabel,
    required this.levels,
  });

  final String id;
  final String name;
  final String subtitle;
  final String imageAsset;
  final String? introVideoAsset;
  final bool unlocked;
  final int completedLevels;
  final int totalLevels;
  final String currentLevelLabel;
  final List<PlanetLevel> levels;
}

class HomeState {
  const HomeState({
    required this.streakDays,
    required this.weeklyStreak,
    required this.selectedMode,
    required this.reviewUnlocked,
    required this.planets,
  });

  final int streakDays;
  final List<StreakDay> weeklyStreak;
  final GameMode selectedMode;
  final bool reviewUnlocked;
  final List<PlanetModel> planets;

  PlanetModel planetById(String id) {
    return planets.firstWhere(
      (p) => p.id == id,
      orElse: () => planets.first,
    );
  }

  HomeState copyWith({
    int? streakDays,
    List<StreakDay>? weeklyStreak,
    GameMode? selectedMode,
    bool? reviewUnlocked,
    List<PlanetModel>? planets,
  }) {
    return HomeState(
      streakDays: streakDays ?? this.streakDays,
      weeklyStreak: weeklyStreak ?? this.weeklyStreak,
      selectedMode: selectedMode ?? this.selectedMode,
      reviewUnlocked: reviewUnlocked ?? this.reviewUnlocked,
      planets: planets ?? this.planets,
    );
  }
}

class SelectedModeNotifier extends Notifier<GameMode> {
  @override
  GameMode build() => GameMode.teaching;

  void setMode(GameMode mode) {
    state = mode;
  }
}

final selectedModeProvider = NotifierProvider<SelectedModeNotifier, GameMode>(
  SelectedModeNotifier.new,
);

List<StreakDay> _buildWeeklyStreak(List<String> activityDates) {
  const labels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: today.weekday - DateTime.monday));
  final dateSet = activityDates.toSet();
  final todayIso = localTodayIsoDate(today);

  return List<StreakDay>.generate(7, (index) {
    final dayDate = monday.add(Duration(days: index));
    final dayIso = localTodayIsoDate(dayDate);
    final active = dateSet.contains(dayIso);

    final status = !active
        ? DayStreakStatus.pending
        : (dayIso == todayIso
            ? DayStreakStatus.todayFlame
            : DayStreakStatus.done);

    return StreakDay(label: labels[index], status: status);
  });
}

class HomeNotifier extends Notifier<HomeState> {
  @override
  HomeState build() {
    final progress = ref.watch(progressProvider);
    final rawMode = ref.watch(selectedModeProvider);

    final familiaCompleted = progress.completedLevelsFor('familia');
    final tiempoCompleted = progress.completedLevelsFor('tiempo');
    final emocionCompleted = progress.completedLevelsFor('emocion');

    final completedMap = <String, List<int>>{
      'familia': familiaCompleted,
      'tiempo': tiempoCompleted,
      'emocion': emocionCompleted,
    };

    final unlockedMap = <String, bool>{
      'familia': true,
      'tiempo': familiaCompleted.length >= 5,
      'emocion':
          familiaCompleted.length >= 5 && tiempoCompleted.length >= 5,
    };

    final planets = WordCatalog.planets.map((bp) {
      final unlocked = unlockedMap[bp.id] ?? false;
      final completedList = completedMap[bp.id] ?? const <int>[];
      final completedSet = completedList.toSet();
      final completedCount = completedSet.length;
      final totalLevels = bp.levels.length;
      final nextLevelNumber = completedCount + 1;

      final currentLevelLabel = !unlocked
          ? 'Bloqueado'
          : (completedCount >= totalLevels
              ? 'Completado'
              : 'Nivel $nextLevelNumber');

      final subtitle = unlocked
          ? '$completedCount de $totalLevels niveles'
          : (bp.lockedSubtitle ?? 'Bloqueado');

      final levels = bp.levels.map((lvl) {
        final LevelStatus status;
        if (completedSet.contains(lvl.number)) {
          status = LevelStatus.completed;
        } else if (unlocked && lvl.number == nextLevelNumber) {
          status = LevelStatus.current;
        } else {
          status = LevelStatus.locked;
        }
        return PlanetLevel(
          number: lvl.number,
          title: lvl.title,
          description: lvl.description,
          status: status,
        );
      }).toList();

      return PlanetModel(
        id: bp.id,
        name: bp.name,
        subtitle: subtitle,
        imageAsset: bp.imageAsset,
        introVideoAsset: bp.introVideoAsset,
        unlocked: unlocked,
        completedLevels: completedCount,
        totalLevels: totalLevels,
        currentLevelLabel: currentLevelLabel,
        levels: levels,
      );
    }).toList();

    final effectiveMode =
        progress.reviewUnlocked ? rawMode : GameMode.teaching;

    return HomeState(
      streakDays: progress.streakDays,
      weeklyStreak: _buildWeeklyStreak(progress.activityDates),
      selectedMode: effectiveMode,
      reviewUnlocked: progress.reviewUnlocked,
      planets: planets,
    );
  }

  void selectMode(GameMode mode) {
    if (mode == GameMode.review && !state.reviewUnlocked) {
      return;
    }
    ref.read(selectedModeProvider.notifier).setMode(mode);
  }
}

final homeProvider = NotifierProvider<HomeNotifier, HomeState>(
  HomeNotifier.new,
);
