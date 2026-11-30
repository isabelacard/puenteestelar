import 'package:flutter/foundation.dart';

class Env {
  static const _definedApiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: '',
  );

  static const _productionApiUrl =
      'https://puenteestelar-api.danielmax547.workers.dev';

  /// --dart-define=API_URL wins; otherwise release builds (web deploy, APK)
  /// use the deployed API and debug builds use the local one.
  static String get apiUrl {
    if (_definedApiUrl.isNotEmpty) {
      return _definedApiUrl;
    }
    if (kReleaseMode) return _productionApiUrl;
    return kIsWeb ? 'http://127.0.0.1:8787' : 'http://10.0.2.2:8787';
  }

  static Uri wsUri(String room) {
    final base = Uri.parse(apiUrl);
    final wsScheme = base.scheme == 'https' ? 'wss' : 'ws';
    return base.replace(scheme: wsScheme, path: '/ws/$room');
  }
}
