import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    required this.planets,
  });

  final int streakDays;
  final List<StreakDay> weeklyStreak;
  final GameMode selectedMode;
  final List<PlanetModel> planets;

  factory HomeState.initial() => const HomeState(
        streakDays: 3,
        weeklyStreak: [
          StreakDay(label: 'L', status: DayStreakStatus.done),
          StreakDay(label: 'M', status: DayStreakStatus.done),
          StreakDay(label: 'M', status: DayStreakStatus.done),
          StreakDay(label: 'J', status: DayStreakStatus.todayFlame),
          StreakDay(label: 'V', status: DayStreakStatus.pending),
          StreakDay(label: 'S', status: DayStreakStatus.pending),
          StreakDay(label: 'D', status: DayStreakStatus.pending),
        ],
        selectedMode: GameMode.teaching,
        planets: [
          PlanetModel(
            id: 'familia',
            name: 'Planeta Familia',
            subtitle: '3 de 5 niveles',
            imageAsset: 'assets/images/planets/planet_family.png',
            unlocked: true,
            completedLevels: 3,
            totalLevels: 5,
            currentLevelLabel: 'Nivel 1',
            levels: [
              PlanetLevel(
                number: 1,
                title: 'Saludos en casa',
                description: 'Aprende señas y palabras básicas del hogar.',
                status: LevelStatus.completed,
              ),
              PlanetLevel(
                number: 2,
                title: 'Mamá, papá y hermanos',
                description: 'Identifica a cada integrante de la familia.',
                status: LevelStatus.completed,
              ),
              PlanetLevel(
                number: 3,
                title: 'Momentos juntos',
                description: 'Construye frases cortas sobre rutinas diarias.',
                status: LevelStatus.current,
              ),
              PlanetLevel(
                number: 4,
                title: 'Pedir ayuda con cariño',
                description: 'Expresa necesidades cotidianas en equipo.',
                status: LevelStatus.locked,
              ),
              PlanetLevel(
                number: 5,
                title: 'Misión Familiar',
                description: 'Desafío final de Planeta Familia.',
                status: LevelStatus.locked,
              ),
            ],
          ),
          PlanetModel(
            id: 'tiempo',
            name: 'Planeta Tiempo',
            subtitle: 'Completa planeta Familia',
            imageAsset: 'assets/images/planets/planet_time_locked.png',
            unlocked: false,
            completedLevels: 0,
            totalLevels: 5,
            currentLevelLabel: 'Bloqueado',
            levels: [],
          ),
        ],
      );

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
    List<PlanetModel>? planets,
  }) {
    return HomeState(
      streakDays: streakDays ?? this.streakDays,
      weeklyStreak: weeklyStreak ?? this.weeklyStreak,
      selectedMode: selectedMode ?? this.selectedMode,
      planets: planets ?? this.planets,
    );
  }
}

class HomeNotifier extends Notifier<HomeState> {
  @override
  HomeState build() => HomeState.initial();

  void selectMode(GameMode mode) {
    state = state.copyWith(selectedMode: mode);
  }
}

final homeProvider = NotifierProvider<HomeNotifier, HomeState>(
  HomeNotifier.new,
);
