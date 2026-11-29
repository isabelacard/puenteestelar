import 'package:flutter/foundation.dart';

class Env {
  static const _definedApiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: '',
  );

  static String get apiUrl {
    if (_definedApiUrl.isNotEmpty) {
      return _definedApiUrl;
    }
    return kIsWeb ? 'http://127.0.0.1:8787' : 'http://10.0.2.2:8787';
  }

  static Uri wsUri(String room) {
    final base = Uri.parse(apiUrl);
    final wsScheme = base.scheme == 'https' ? 'wss' : 'ws';
    return base.replace(scheme: wsScheme, path: '/ws/$room');
  }
}
