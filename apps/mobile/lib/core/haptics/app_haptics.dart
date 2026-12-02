import 'dart:async';

import 'package:flutter/widgets.dart';

import 'haptics_backend_io.dart'
    if (dart.library.js_interop) 'haptics_backend_web.dart' as backend;

/// Tactile vibration feedback for mobile buttons and validation waiting states.
///
/// Works natively on Android (via [Vibrator] channel + [HapticFeedback] fallback),
/// iOS (via Taptic Engine [HapticFeedback]), and mobile web browsers supporting
/// `navigator.vibrate`.
abstract final class AppHaptics {
  static const Duration _validationInterval = Duration(milliseconds: 1800);

  static bool _validationActive = false;
  static bool _appInBackground = false;
  static Timer? _validationTimer;
  static AppLifecycleListener? _lifecycleListener;

  /// Crisp short vibration when pressing any interactive button.
  static void buttonTap() => backend.triggerButtonTap();

  /// Single double-pulse cue indicating the app is awaiting validation.
  static void validationPulse() => backend.triggerValidationPulse();

  /// Positive double-tap feedback when a validation is approved.
  static void validationApproved() {
    stopValidationLoop();
    backend.triggerValidationApproved();
  }

  /// Distinct alert buzz when a validation is rejected.
  static void validationRejected() {
    stopValidationLoop();
    backend.triggerValidationRejected();
  }

  /// Stops any active vibration immediately.
  static void cancel() => backend.cancelVibration();

  /// Starts rhythmic vibration pulses while the session waits for validation.
  /// Safe to call repeatedly; stops automatically if the app goes to background.
  static void startValidationLoop() {
    _ensureLifecycleListener();
    if (_validationActive) return;
    _validationActive = true;
    if (_appInBackground) return;
    _startTimerAndPulse();
  }

  /// Stops the validation vibration loop and cancels any in-flight pulse.
  static void stopValidationLoop() {
    _validationActive = false;
    _validationTimer?.cancel();
    _validationTimer = null;
    backend.cancelVibration();
  }

  static void _startTimerAndPulse() {
    _validationTimer?.cancel();
    backend.triggerValidationPulse();
    _validationTimer = Timer.periodic(_validationInterval, (_) {
      if (_validationActive && !_appInBackground) {
        backend.triggerValidationPulse();
      }
    });
  }

  static void _ensureLifecycleListener() {
    if (_lifecycleListener != null) return;
    try {
      _lifecycleListener = AppLifecycleListener(
        onPause: _handleBackground,
        onHide: _handleBackground,
        onInactive: _handleBackground,
        onResume: _handleForeground,
      );
    } catch (_) {
      // WidgetsBinding may not be initialized in pure Dart unit tests.
    }
  }

  static void _handleBackground() {
    _appInBackground = true;
    _validationTimer?.cancel();
    _validationTimer = null;
    backend.cancelVibration();
  }

  static void _handleForeground() {
    if (!_appInBackground) return;
    _appInBackground = false;
    if (_validationActive && _validationTimer == null) {
      _startTimerAndPulse();
    }
  }
}
