import 'package:flutter/material.dart';

/// Single word entry inside a level of Modo Enseñanza.
class WordEntry {
  const WordEntry({
    required this.slug,
    required this.displayWord,
    required this.fallbackIcon,
  });

  final String slug;
  final String displayWord;
  final IconData fallbackIcon;

  /// Uppercase characters preserving Spanish Ñ and accented vowels (Á, É, Í, Ó, Ú).
  List<String> get letters {
    final upper = displayWord.toUpperCase().trim();
    return List<String>.generate(upper.length, (i) => upper[i]);
  }

  String get imageAsset => 'assets/images/words/$slug.png';

  String get signVideoAsset => 'assets/videos/signs/$slug.mp4';
}

/// Blueprint of one level (5 words) inside a planet.
class TeachingLevelSpec {
  const TeachingLevelSpec({
    required this.number,
    required this.title,
    required this.words,
  });

  final int number;
  final String title;
  final List<WordEntry> words;

  String get description {
    final names = words.map((w) => w.displayWord).join(', ');
    return 'Aprende: $names.';
  }
}

/// Blueprint of one planet (5 levels = 25 words).
class TeachingPlanetSpec {
  const TeachingPlanetSpec({
    required this.id,
    required this.name,
    required this.subtitleTag,
    required this.imageAsset,
    this.introVideoAsset,
    this.lockedSubtitle,
    required this.levels,
  });

  final String id;
  final String name;
  final String subtitleTag;
  final String imageAsset;
  final String? introVideoAsset;
  final String? lockedSubtitle;
  final List<TeachingLevelSpec> levels;
}

/// Source of truth for all 3 planets, 15 levels, and 75 Spanish/LSC words,
/// plus dactylology asset mapping and accent-tolerant letter matching.
abstract final class WordCatalog {
  static const List<TeachingPlanetSpec> planets = [
    TeachingPlanetSpec(
      id: 'familia',
      name: 'Planeta Hogar',
      subtitleTag: 'Familia',
      imageAsset: 'assets/images/planets/planet_family.png',
      introVideoAsset: 'assets/videos/planets/hogar.mp4',
      levels: [
        TeachingLevelSpec(
          number: 1,
          title: 'Mamá, papá y bebé',
          words: [
            WordEntry(
              slug: 'mama',
              displayWord: 'Mamá',
              fallbackIcon: Icons.face_3_rounded,
            ),
            WordEntry(
              slug: 'papa',
              displayWord: 'Papá',
              fallbackIcon: Icons.face_6_rounded,
            ),
            WordEntry(
              slug: 'hijo',
              displayWord: 'Hijo',
              fallbackIcon: Icons.boy_rounded,
            ),
            WordEntry(
              slug: 'hija',
              displayWord: 'Hija',
              fallbackIcon: Icons.girl_rounded,
            ),
            WordEntry(
              slug: 'bebe',
              displayWord: 'Bebé',
              fallbackIcon: Icons.child_care_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 2,
          title: 'Hermanos y abuelos',
          words: [
            WordEntry(
              slug: 'hermano',
              displayWord: 'Hermano',
              fallbackIcon: Icons.accessibility_new_rounded,
            ),
            WordEntry(
              slug: 'hermana',
              displayWord: 'Hermana',
              fallbackIcon: Icons.woman_rounded,
            ),
            WordEntry(
              slug: 'abuelo',
              displayWord: 'Abuelo',
              fallbackIcon: Icons.elderly_rounded,
            ),
            WordEntry(
              slug: 'abuela',
              displayWord: 'Abuela',
              fallbackIcon: Icons.elderly_woman_rounded,
            ),
            WordEntry(
              slug: 'tio',
              displayWord: 'Tío',
              fallbackIcon: Icons.person_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 3,
          title: 'Familia cercana',
          words: [
            WordEntry(
              slug: 'tia',
              displayWord: 'Tía',
              fallbackIcon: Icons.person_2_rounded,
            ),
            WordEntry(
              slug: 'primo',
              displayWord: 'Primo',
              fallbackIcon: Icons.boy_rounded,
            ),
            WordEntry(
              slug: 'prima',
              displayWord: 'Prima',
              fallbackIcon: Icons.girl_rounded,
            ),
            WordEntry(
              slug: 'esposo',
              displayWord: 'Esposo',
              fallbackIcon: Icons.favorite_rounded,
            ),
            WordEntry(
              slug: 'esposa',
              displayWord: 'Esposa',
              fallbackIcon: Icons.favorite_border_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 4,
          title: 'Familia extendida',
          words: [
            WordEntry(
              slug: 'familia',
              displayWord: 'Familia',
              fallbackIcon: Icons.family_restroom_rounded,
            ),
            WordEntry(
              slug: 'pariente',
              displayWord: 'Pariente',
              fallbackIcon: Icons.groups_rounded,
            ),
            WordEntry(
              slug: 'cunado',
              displayWord: 'Cuñado',
              fallbackIcon: Icons.people_rounded,
            ),
            WordEntry(
              slug: 'cunada',
              displayWord: 'Cuñada',
              fallbackIcon: Icons.people_outline_rounded,
            ),
            WordEntry(
              slug: 'nieto',
              displayWord: 'Nieto',
              fallbackIcon: Icons.child_friendly_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 5,
          title: 'Misión Familiar',
          words: [
            WordEntry(
              slug: 'hijastro',
              displayWord: 'Hijastro',
              fallbackIcon: Icons.boy_rounded,
            ),
            WordEntry(
              slug: 'hijastra',
              displayWord: 'Hijastra',
              fallbackIcon: Icons.girl_rounded,
            ),
            WordEntry(
              slug: 'padrastro',
              displayWord: 'Padrastro',
              fallbackIcon: Icons.home_rounded,
            ),
            WordEntry(
              slug: 'madrastra',
              displayWord: 'Madrastra',
              fallbackIcon: Icons.cottage_rounded,
            ),
            WordEntry(
              slug: 'suegro',
              displayWord: 'Suegro',
              fallbackIcon: Icons.elderly_rounded,
            ),
          ],
        ),
      ],
    ),
    TeachingPlanetSpec(
      id: 'tiempo',
      name: 'Planeta Tiempo',
      subtitleTag: 'Rutinas y Horarios',
      imageAsset: 'assets/images/planets/planet_time_locked.png',
      introVideoAsset: 'assets/videos/planets/tiempo.mp4',
      lockedSubtitle: 'Completa Planeta Hogar',
      levels: [
        TeachingLevelSpec(
          number: 1,
          title: 'El día y la noche',
          words: [
            WordEntry(
              slug: 'hoy',
              displayWord: 'Hoy',
              fallbackIcon: Icons.today_rounded,
            ),
            WordEntry(
              slug: 'ayer',
              displayWord: 'Ayer',
              fallbackIcon: Icons.history_rounded,
            ),
            WordEntry(
              slug: 'manana',
              displayWord: 'Mañana',
              fallbackIcon: Icons.wb_twilight_rounded,
            ),
            WordEntry(
              slug: 'noche',
              displayWord: 'Noche',
              fallbackIcon: Icons.nightlight_round,
            ),
            WordEntry(
              slug: 'dia',
              displayWord: 'Día',
              fallbackIcon: Icons.wb_sunny_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 2,
          title: 'Momentos del día',
          words: [
            WordEntry(
              slug: 'tarde',
              displayWord: 'Tarde',
              fallbackIcon: Icons.sunny_snowing,
            ),
            WordEntry(
              slug: 'hora',
              displayWord: 'Hora',
              fallbackIcon: Icons.access_time_filled_rounded,
            ),
            WordEntry(
              slug: 'antes',
              displayWord: 'Antes',
              fallbackIcon: Icons.fast_rewind_rounded,
            ),
            WordEntry(
              slug: 'despues',
              displayWord: 'Después',
              fallbackIcon: Icons.fast_forward_rounded,
            ),
            WordEntry(
              slug: 'pronto',
              displayWord: 'Pronto',
              fallbackIcon: Icons.bolt_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 3,
          title: 'Días entre semana',
          words: [
            WordEntry(
              slug: 'lunes',
              displayWord: 'Lunes',
              fallbackIcon: Icons.calendar_view_day_rounded,
            ),
            WordEntry(
              slug: 'martes',
              displayWord: 'Martes',
              fallbackIcon: Icons.event_note_rounded,
            ),
            WordEntry(
              slug: 'miercoles',
              displayWord: 'Miércoles',
              fallbackIcon: Icons.date_range_rounded,
            ),
            WordEntry(
              slug: 'jueves',
              displayWord: 'Jueves',
              fallbackIcon: Icons.event_available_rounded,
            ),
            WordEntry(
              slug: 'viernes',
              displayWord: 'Viernes',
              fallbackIcon: Icons.celebration_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 4,
          title: 'Calendario estelar',
          words: [
            WordEntry(
              slug: 'sabado',
              displayWord: 'Sábado',
              fallbackIcon: Icons.weekend_rounded,
            ),
            WordEntry(
              slug: 'domingo',
              displayWord: 'Domingo',
              fallbackIcon: Icons.beach_access_rounded,
            ),
            WordEntry(
              slug: 'semana',
              displayWord: 'Semana',
              fallbackIcon: Icons.view_week_rounded,
            ),
            WordEntry(
              slug: 'mes',
              displayWord: 'Mes',
              fallbackIcon: Icons.calendar_month_rounded,
            ),
            WordEntry(
              slug: 'ano',
              displayWord: 'Año',
              fallbackIcon: Icons.public_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 5,
          title: 'Misión del Tiempo',
          words: [
            WordEntry(
              slug: 'temprano',
              displayWord: 'Temprano',
              fallbackIcon: Icons.alarm_rounded,
            ),
            WordEntry(
              slug: 'calendario',
              displayWord: 'Calendario',
              fallbackIcon: Icons.calendar_today_rounded,
            ),
            WordEntry(
              slug: 'horario',
              displayWord: 'Horario',
              fallbackIcon: Icons.schedule_rounded,
            ),
            WordEntry(
              slug: 'rutina',
              displayWord: 'Rutina',
              fallbackIcon: Icons.repeat_rounded,
            ),
            WordEntry(
              slug: 'puntualidad',
              displayWord: 'Puntualidad',
              fallbackIcon: Icons.timer_rounded,
            ),
          ],
        ),
      ],
    ),
    TeachingPlanetSpec(
      id: 'emocion',
      name: 'Planeta Emoción',
      subtitleTag: 'Sentimientos y Expresión',
      imageAsset: 'assets/images/planets/planet_side_cyan.png',
      // TODO: Set to 'assets/videos/planets/emocion.mp4' once the video is added.
      introVideoAsset: null,
      lockedSubtitle: 'Completa Planeta Tiempo',
      levels: [
        TeachingLevelSpec(
          number: 1,
          title: 'Primeras emociones',
          words: [
            WordEntry(
              slug: 'bien',
              displayWord: 'Bien',
              fallbackIcon: Icons.thumb_up_rounded,
            ),
            WordEntry(
              slug: 'mal',
              displayWord: 'Mal',
              fallbackIcon: Icons.thumb_down_rounded,
            ),
            WordEntry(
              slug: 'feliz',
              displayWord: 'Feliz',
              fallbackIcon: Icons.sentiment_very_satisfied_rounded,
            ),
            WordEntry(
              slug: 'triste',
              displayWord: 'Triste',
              fallbackIcon: Icons.sentiment_dissatisfied_rounded,
            ),
            WordEntry(
              slug: 'enojado',
              displayWord: 'Enojado',
              fallbackIcon: Icons.mood_bad_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 2,
          title: 'Sentir y expresar',
          words: [
            WordEntry(
              slug: 'amor',
              displayWord: 'Amor',
              fallbackIcon: Icons.favorite_rounded,
            ),
            WordEntry(
              slug: 'miedo',
              displayWord: 'Miedo',
              fallbackIcon: Icons.warning_amber_rounded,
            ),
            WordEntry(
              slug: 'llorar',
              displayWord: 'Llorar',
              fallbackIcon: Icons.water_drop_rounded,
            ),
            WordEntry(
              slug: 'reir',
              displayWord: 'Reír',
              fallbackIcon: Icons.sentiment_satisfied_alt_rounded,
            ),
            WordEntry(
              slug: 'calma',
              displayWord: 'Calma',
              fallbackIcon: Icons.spa_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 3,
          title: 'Cuidar el corazón',
          words: [
            WordEntry(
              slug: 'cansado',
              displayWord: 'Cansado',
              fallbackIcon: Icons.bedtime_rounded,
            ),
            WordEntry(
              slug: 'asustado',
              displayWord: 'Asustado',
              fallbackIcon: Icons.flash_on_rounded,
            ),
            WordEntry(
              slug: 'sorpresa',
              displayWord: 'Sorpresa',
              fallbackIcon: Icons.auto_awesome_rounded,
            ),
            WordEntry(
              slug: 'carino',
              displayWord: 'Cariño',
              fallbackIcon: Icons.volunteer_activism_rounded,
            ),
            WordEntry(
              slug: 'abrazo',
              displayWord: 'Abrazo',
              fallbackIcon: Icons.diversity_1_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 4,
          title: 'Emociones profundas',
          words: [
            WordEntry(
              slug: 'orgullo',
              displayWord: 'Orgullo',
              fallbackIcon: Icons.emoji_events_rounded,
            ),
            WordEntry(
              slug: 'timidez',
              displayWord: 'Timidez',
              fallbackIcon: Icons.visibility_off_rounded,
            ),
            WordEntry(
              slug: 'aburrido',
              displayWord: 'Aburrido',
              fallbackIcon: Icons.sentiment_neutral_rounded,
            ),
            WordEntry(
              slug: 'ansioso',
              displayWord: 'Ansioso',
              fallbackIcon: Icons.waves_rounded,
            ),
            WordEntry(
              slug: 'culpable',
              displayWord: 'Culpable',
              fallbackIcon: Icons.psychology_alt_rounded,
            ),
          ],
        ),
        TeachingLevelSpec(
          number: 5,
          title: 'Misión Emoción',
          words: [
            WordEntry(
              slug: 'tranquilidad',
              displayWord: 'Tranquilidad',
              fallbackIcon: Icons.self_improvement_rounded,
            ),
            WordEntry(
              slug: 'paciencia',
              displayWord: 'Paciencia',
              fallbackIcon: Icons.hourglass_bottom_rounded,
            ),
            WordEntry(
              slug: 'empatia',
              displayWord: 'Empatía',
              fallbackIcon: Icons.connect_without_contact_rounded,
            ),
            WordEntry(
              slug: 'aceptacion',
              displayWord: 'Aceptación',
              fallbackIcon: Icons.handshake_rounded,
            ),
            WordEntry(
              slug: 'gratitud',
              displayWord: 'Gratitud',
              fallbackIcon: Icons.stars_rounded,
            ),
          ],
        ),
      ],
    ),
  ];

  static const List<String> spanishAlphabet = [
    'A',
    'B',
    'C',
    'D',
    'E',
    'F',
    'G',
    'H',
    'I',
    'J',
    'K',
    'L',
    'M',
    'N',
    'Ñ',
    'O',
    'P',
    'Q',
    'R',
    'S',
    'T',
    'U',
    'V',
    'W',
    'X',
    'Y',
    'Z',
  ];

  static const List<String> accentedVowels = ['Á', 'É', 'Í', 'Ó', 'Ú'];

  static TeachingPlanetSpec planetById(String planetId) {
    return planets.firstWhere(
      (p) => p.id == planetId,
      orElse: () => planets.first,
    );
  }

  static TeachingLevelSpec levelFor(String planetId, int levelNumber) {
    final planet = planetById(planetId);
    return planet.levels.firstWhere(
      (lvl) => lvl.number == levelNumber,
      orElse: () => planet.levels.first,
    );
  }

  /// Strips accents (Á->A, É->E, Í->I, Ó->O, Ú->U) while preserving Ñ.
  static String normalizeSpanishChar(String raw) {
    final c = raw.trim().toUpperCase();
    if (c.isEmpty) return '';
    return switch (c[0]) {
      'Á' => 'A',
      'É' => 'E',
      'Í' => 'I',
      'Ó' => 'O',
      'Ú' || 'Ü' => 'U',
      _ => c[0],
    };
  }

  static bool hasTildeAccent(String ch) {
    final upper = ch.trim().toUpperCase();
    return upper == 'Á' ||
        upper == 'É' ||
        upper == 'Í' ||
        upper == 'Ó' ||
        upper == 'Ú';
  }

  /// First uppercase char of [raw], composing a decomposed acute accent
  /// (e.g. "A" + U+0301 → "Á") so NFC tags written either way match.
  static String canonicalSpanishChar(String raw) {
    final c = raw.trim().toUpperCase();
    if (c.isEmpty) return '';
    if (c.length > 1 && c.codeUnitAt(1) == 0x0301) {
      const composed = {'A': 'Á', 'E': 'É', 'I': 'Í', 'O': 'Ó', 'U': 'Ú'};
      return composed[c[0]] ?? c[0];
    }
    return c[0];
  }

  /// Accent-sensitive match for both ABC and DT decks: Á ≠ A, Ñ ≠ N.
  static bool matchesTargetLetter(String input, String target) {
    final a = canonicalSpanishChar(input);
    final b = canonicalSpanishChar(target);
    return a.isNotEmpty && a == b;
  }

  /// Returns the bundled PNG asset path for any of the 27 base LSC handshapes.
  /// For accented vowels (Á..Ú), returns the base vowel PNG; callers should
  /// render the upward tilde arrow overlay when [hasTildeAccent] is true.
  static String dactylologyAssetForChar(String rawChar) {
    final norm = normalizeSpanishChar(rawChar);
    if (norm == 'Ñ') return 'assets/images/dactylology/dt_ny.png';
    if (norm.length == 1 &&
        norm.codeUnitAt(0) >= 65 &&
        norm.codeUnitAt(0) <= 90) {
      return 'assets/images/dactylology/dt_${norm.toLowerCase()}.png';
    }
    return 'assets/images/dactylology/dt_a.png';
  }
}
