import 'dart:js_interop';
import 'dart:js_interop_unsafe';

void _webVibrate(JSAny pattern) {
  try {
    final nav = globalContext.getProperty<JSAny?>('navigator'.toJS);
    if (nav == null || !nav.isA<JSObject>()) return;
    final navigatorObj = nav as JSObject;
    if (!navigatorObj.hasProperty('vibrate'.toJS).toDart) return;
    navigatorObj.callMethod<JSAny?>('vibrate'.toJS, pattern);
  } catch (_) {
    // Vibration API unavailable or blocked by browser policy.
  }
}

JSArray<JSNumber> _toJsList(List<int> durations) {
  return durations.map((ms) => ms.toJS).toList().toJS;
}

void triggerButtonTap() => _webVibrate(25.toJS);

void triggerValidationPulse() => _webVibrate(_toJsList(const [90, 110, 90]));

void triggerValidationApproved() => _webVibrate(_toJsList(const [55, 70, 95]));

void triggerValidationRejected() => _webVibrate(_toJsList(const [140, 80, 140]));

void cancelVibration() => _webVibrate(0.toJS);
