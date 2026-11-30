import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Single owner of the app's orientation.
///
/// The app is portrait; landscape screens call [acquireLandscape] in initState
/// and [releaseLandscape] in dispose. A counter avoids the race where an old
/// landscape screen's dispose (portrait) lands after a new one's initState
/// (landscape) and leaves the phone stuck in portrait.
abstract final class OrientationLock {
  static int _landscapeHolders = 0;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static bool get wantsLandscape => _landscapeHolders > 0;

  static Future<void> init() => apply();

  static Future<void> acquireLandscape() {
    _landscapeHolders++;
    return apply();
  }

  static Future<void> releaseLandscape() {
    if (_landscapeHolders > 0) _landscapeHolders--;
    return apply();
  }

  /// Re-sends the current request (safe to call repeatedly).
  static Future<void> apply() async {
    if (!_supported) return;
    await SystemChrome.setPreferredOrientations(
      wantsLandscape
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
  }
}
