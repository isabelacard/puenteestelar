import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../progress/providers/progress_provider.dart';
import '../domain/badge_model.dart';

class _BadgeDefinition {
  const _BadgeDefinition({
    required this.id,
    required this.title,
    required this.category,
    required this.condition,
    required this.description,
    required this.assetPath,
    required this.target,
    required this.progressUnit,
  });

  final String id;
  final String title;
  final String category;
  final String condition;
  final String description;
  final String assetPath;
  final int target;
  final String progressUnit;
}

const List<_BadgeDefinition> _badgeCatalog = [
  _BadgeDefinition(
    id: 'primer_contacto',
    title: 'Primer contacto',
    category: 'Primera misión',
    condition: 'Completar por primera vez un nivel en equipo.',
    description:
        'Representa el inicio de su aventura y el primer logro conseguido en equipo.',
    assetPath: 'assets/images/badges/badge_1.png',
    target: 1,
    progressUnit: 'nivel',
  ),
  _BadgeDefinition(
    id: 'en_orbita',
    title: 'En órbita',
    category: 'Constancia',
    condition: 'Completar 3 niveles de una sección.',
    description:
        'Simboliza cómo ambos conocimientos se mantienen conectados para avanzar.',
    assetPath: 'assets/images/badges/badge_2.png',
    target: 3,
    progressUnit: 'niveles',
  ),
  _BadgeDefinition(
    id: 'alienigena_experto',
    title: 'Alienígena experto',
    category: 'Aprendizaje LSC',
    condition:
        'Reconocer correctamente cinco señas de LSC durante el modo repaso.',
    description:
        'El alien representa el descubrimiento de una nueva forma de comunicarse.',
    assetPath: 'assets/images/badges/badge_3.png',
    target: 5,
    progressUnit: 'señas LSC',
  ),
  _BadgeDefinition(
    id: 'territorio_lunar',
    title: 'Territorio lunar',
    category: 'Aprendizaje español',
    condition:
        'Escribir correctamente cinco palabras en español durante el modo repaso.',
    description:
        'La bandera representa un territorio conquistado gracias al aprendizaje.',
    assetPath: 'assets/images/badges/badge_4.png',
    target: 5,
    progressUnit: 'palabras',
  ),
  _BadgeDefinition(
    id: 'estrella_gemela',
    title: 'Estrella gemela',
    category: 'Logro compartido',
    condition: 'Completar exitosamente una sección entera (cinco niveles).',
    description:
        'Celebra el logro de completar un planeta entero trabajando en equipo.',
    assetPath: 'assets/images/badges/badge_5.png',
    target: 1,
    progressUnit: 'planeta',
  ),
  _BadgeDefinition(
    id: 'ojo_de_cometa',
    title: 'Ojo de cometa',
    category: 'Precisión',
    condition:
        'Completar tres niveles consecutivos sin necesitar pistas adicionales.',
    description:
        'Premia la atención, la observación y la confianza en lo aprendido.',
    assetPath: 'assets/images/badges/badge_6.png',
    target: 3,
    progressUnit: 'niveles seguidos',
  ),
  _BadgeDefinition(
    id: 'astronauta_veterano',
    title: 'Astronauta veterano',
    category: 'Experiencia',
    condition: 'Completar 2 secciones de juego enteras.',
    description:
        'Representa la constancia y el compromiso con seguir aprendiendo.',
    assetPath: 'assets/images/badges/badge_7.png',
    target: 2,
    progressUnit: 'planetas',
  ),
  _BadgeDefinition(
    id: 'despegue',
    title: 'Despegue',
    category: 'Superación',
    condition:
        'Corregir la formación de tres palabras durante una partida (LSC o español).',
    description:
        'El cohete representa el impulso que nace de intentarlo nuevamente.',
    assetPath: 'assets/images/badges/badge_8.png',
    target: 3,
    progressUnit: 'correcciones',
  ),
  _BadgeDefinition(
    id: 'explorador_cosmico',
    title: 'Explorador cósmico',
    category: 'Dominio',
    condition:
        'Completar todas las secciones disponibles en el juego (los 3 planetas).',
    description:
        'El telescopio representa la curiosidad por seguir descubriendo y explorando.',
    assetPath: 'assets/images/badges/badge_9.png',
    target: 3,
    progressUnit: 'planetas',
  ),
];

class BadgeFilterNotifier extends Notifier<BadgeFilter> {
  @override
  BadgeFilter build() => BadgeFilter.all;

  void setFilter(BadgeFilter filter) {
    state = filter;
  }
}

final badgeFilterProvider = NotifierProvider<BadgeFilterNotifier, BadgeFilter>(
  BadgeFilterNotifier.new,
);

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
}

class BadgesNotifier extends Notifier<BadgesState> {
  @override
  BadgesState build() {
    final progress = ref.watch(progressProvider);
    final filter = ref.watch(badgeFilterProvider);

    final badges = _badgeCatalog.map((def) {
      final serverBadge = progress.badgeProgress(def.id);
      final earned = serverBadge?.earned ?? false;
      final currentProgress =
          (serverBadge?.progress ?? 0).clamp(0, def.target);

      return StarBadge(
        id: def.id,
        title: def.title,
        category: def.category,
        condition: def.condition,
        description: def.description,
        assetPath: def.assetPath,
        earned: earned,
        progress: currentProgress,
        target: def.target,
        progressUnit: def.progressUnit,
        unlockedAt: serverBadge?.unlockedAt,
      );
    }).toList();

    return BadgesState(filter: filter, badges: badges);
  }

  void setFilter(BadgeFilter filter) {
    ref.read(badgeFilterProvider.notifier).setFilter(filter);
  }
}

final badgesProvider = NotifierProvider<BadgesNotifier, BadgesState>(
  BadgesNotifier.new,
);
