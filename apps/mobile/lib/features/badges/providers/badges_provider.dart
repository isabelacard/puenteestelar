import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/badge_model.dart';

class BadgesState {
  const BadgesState({
    required this.filter,
    required this.badges,
  });

  final BadgeFilter filter;
  final List<StarBadge> badges;

  List<StarBadge> get filteredBadges => switch (filter) {
        BadgeFilter.all => badges,
        BadgeFilter.earned => badges.where((b) => b.earned).toList(),
        BadgeFilter.locked => badges.where((b) => !b.earned).toList(),
      };

  List<StarBadge> get earnedBadges => badges.where((b) => b.earned).toList();

  factory BadgesState.initial() => const BadgesState(
        filter: BadgeFilter.all,
        badges: [
          StarBadge(
            id: '1',
            title: 'Primer contacto',
            description: 'Completaron su primera lección juntos.',
            assetPath: 'assets/images/badges/badge_1.png',
            earned: true,
          ),
          StarBadge(
            id: '2',
            title: 'En órbita',
            description: 'Alcanzaron 3 días seguidos de exploración.',
            assetPath: 'assets/images/badges/badge_2.png',
            earned: true,
          ),
          StarBadge(
            id: '3',
            title: 'Alien experto',
            description: 'Personalizaron a Molly y a Daniel.',
            assetPath: 'assets/images/badges/badge_3.png',
            earned: true,
          ),
          StarBadge(
            id: '4',
            title: 'Territorio lunar',
            description: 'Completaron el nivel 1 de Planeta Familia.',
            assetPath: 'assets/images/badges/badge_4.png',
            earned: true,
          ),
          StarBadge(
            id: '5',
            title: 'Estrella gemela',
            description: 'Superaron el nivel 2 en equipo.',
            assetPath: 'assets/images/badges/badge_5.png',
            earned: true,
          ),
          StarBadge(
            id: '6',
            title: 'Rayo estelar',
            description: 'Respondieron 5 tarjetas seguidas sin errores.',
            assetPath: 'assets/images/badges/badge_6.png',
            earned: true,
          ),
          StarBadge(
            id: '7',
            title: 'Explorador cósmico',
            description: 'Completa todos los niveles de Planeta Familia.',
            assetPath: 'assets/images/badges/badge_7.png',
            earned: false,
          ),
          StarBadge(
            id: '8',
            title: 'Despegue lunar',
            description: 'Desbloquea Planeta Tiempo.',
            assetPath: 'assets/images/badges/badge_8.png',
            earned: false,
          ),
          StarBadge(
            id: '9',
            title: 'Avistamiento espacial',
            description: 'Completa tu primera sesión en Modo Repaso.',
            assetPath: 'assets/images/badges/badge_9.png',
            earned: false,
          ),
        ],
      );

  BadgesState copyWith({
    BadgeFilter? filter,
    List<StarBadge>? badges,
  }) {
    return BadgesState(
      filter: filter ?? this.filter,
      badges: badges ?? this.badges,
    );
  }
}

class BadgesNotifier extends Notifier<BadgesState> {
  @override
  BadgesState build() => BadgesState.initial();

  void setFilter(BadgeFilter filter) {
    state = state.copyWith(filter: filter);
  }
}

final badgesProvider = NotifierProvider<BadgesNotifier, BadgesState>(
  BadgesNotifier.new,
);
