import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';

class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.db,
    required this.runtime,
    required this.timestamp,
  });

  final String status;
  final String db;
  final String runtime;
  final String timestamp;

  bool get isHealthy => status == 'ok' && db == 'up';

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      status: json['status']?.toString() ?? 'unknown',
      db: json['db']?.toString() ?? 'unknown',
      runtime: json['runtime']?.toString() ?? 'unknown',
      timestamp: json['timestamp']?.toString() ?? '',
    );
  }
}

class HealthRepository {
  const HealthRepository(this._dio);

  final Dio _dio;

  Future<HealthStatus> checkHealth() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/health');
    return HealthStatus.fromJson(response.data ?? const {});
  }
}

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(dioProvider));
});

final healthStatusProvider = FutureProvider.autoDispose<HealthStatus>((ref) {
  return ref.watch(healthRepositoryProvider).checkHealth();
});
