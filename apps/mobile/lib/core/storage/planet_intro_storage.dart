import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists per-user flags for whether a planet's intro LSC video has already
/// been shown on the first visit to that planet.
class PlanetIntroStorage {
  static const _keyPrefix = 'puente_planet_intro_seen';

  String _key(String userId, String planetId) {
    final normalizedUser = userId.trim().isEmpty ? 'guest' : userId.trim();
    return '${_keyPrefix}_${normalizedUser}_$planetId';
  }

  Future<bool> hasSeen({
    required String userId,
    required String planetId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(userId, planetId)) ?? false;
  }

  Future<void> markSeen({
    required String userId,
    required String planetId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(userId, planetId), true);
  }
}

final planetIntroStorageProvider = Provider<PlanetIntroStorage>(
  (ref) => PlanetIntroStorage(),
);
