import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('puenteestelar/haptics');

bool get _isAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

Future<void> _vibrateAndroid(
  List<int> timings,
  List<int> amplitudes, {
  required Future<void> Function() fallback,
}) async {
  try {
    await _channel.invokeMethod<void>('vibrate', {
      'timings': timings,
      'amplitudes': amplitudes,
    });
  } catch (_) {
    try {
      await fallback();
    } catch (_) {
      // Ignore on unsupported environments (e.g. headless tests).
    }
  }
}

void triggerButtonTap() {
  if (_isAndroid) {
    unawaited(
      _vibrateAndroid(
        const [28],
        const [140],
        fallback: HapticFeedback.mediumImpact,
      ),
    );
  } else if (_isIos) {
    unawaited(HapticFeedback.mediumImpact());
  }
}

void triggerValidationPulse() {
  if (_isAndroid) {
    unawaited(
      _vibrateAndroid(
        const [0, 90, 110, 90],
        const [0, 190, 0, 190],
        fallback: HapticFeedback.heavyImpact,
      ),
    );
  } else if (_isIos) {
    unawaited(HapticFeedback.heavyImpact());
    Timer(const Duration(milliseconds: 140), () {
      unawaited(HapticFeedback.mediumImpact());
    });
  }
}

void triggerValidationApproved() {
  if (_isAndroid) {
    unawaited(
      _vibrateAndroid(
        const [0, 55, 70, 95],
        const [0, 180, 0, 220],
        fallback: HapticFeedback.mediumImpact,
      ),
    );
  } else if (_isIos) {
    unawaited(HapticFeedback.mediumImpact());
    Timer(const Duration(milliseconds: 110), () {
      unawaited(HapticFeedback.heavyImpact());
    });
  }
}

void triggerValidationRejected() {
  if (_isAndroid) {
    unawaited(
      _vibrateAndroid(
        const [0, 140, 80, 140],
        const [0, 230, 0, 230],
        fallback: HapticFeedback.vibrate,
      ),
    );
  } else if (_isIos) {
    unawaited(HapticFeedback.vibrate());
  }
}

void cancelVibration() {
  if (_isAndroid) {
    unawaited(
      _channel.invokeMethod<void>('cancel').catchError((Object _) {}),
    );
  }
}
