import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class CharacterServerDto {
  const CharacterServerDto({
    required this.name,
    required this.config,
  });

  final String name;
  final Map<String, dynamic> config;

  factory CharacterServerDto.fromJson(
    Map<String, dynamic>? json, {
    required String fallbackName,
  }) {
    if (json == null) {
      return CharacterServerDto(
        name: fallbackName,
        config: const {'hair': 0, 'backHair': 0, 'antenna': 0, 'color': 0},
      );
    }
    return CharacterServerDto(
      name: (json['name'] as String?) ?? fallbackName,
      config: Map<String, dynamic>.from(
        (json['config'] as Map?) ??
            const {'hair': 0, 'backHair': 0, 'antenna': 0, 'color': 0},
      ),
    );
  }
}

class UserDto {
  const UserDto({
    required this.id,
    required this.email,
    required this.displayName,
    required this.phone,
    required this.onboardingCompleted,
    required this.caregiver,
    required this.child,
  });

  final String id;
  final String email;
  final String displayName;
  final String phone;
  final bool onboardingCompleted;
  final CharacterServerDto caregiver;
  final CharacterServerDto child;

  factory UserDto.fromJson(Map<String, dynamic> json) {
    return UserDto(
      id: (json['id'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? 'Molly',
      phone: (json['phone'] as String?) ?? '',
      onboardingCompleted: (json['onboardingCompleted'] as bool?) ?? false,
      caregiver: CharacterServerDto.fromJson(
        json['caregiver'] as Map<String, dynamic>?,
        fallbackName: 'Molly',
      ),
      child: CharacterServerDto.fromJson(
        json['child'] as Map<String, dynamic>?,
        fallbackName: 'Daniel',
      ),
    );
  }
}

class AuthSessionDto {
  const AuthSessionDto({
    required this.token,
    required this.user,
  });

  final String token;
  final UserDto user;

  factory AuthSessionDto.fromJson(Map<String, dynamic> json) {
    return AuthSessionDto(
      token: (json['token'] as String?) ?? '',
      user: UserDto.fromJson(
        Map<String, dynamic>.from((json['user'] as Map?) ?? const {}),
      ),
    );
  }
}

class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<AuthSessionDto> register({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'phone': phone.trim(),
        },
      );
      return AuthSessionDto.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AuthSessionDto> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      return AuthSessionDto.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<UserDto> getMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/auth/me');
      final userJson = Map<String, dynamic>.from(
        (response.data?['user'] as Map?) ?? const {},
      );
      return UserDto.fromJson(userJson);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<UserDto> updateProfile({
    String? displayName,
    String? email,
    String? phone,
    String? password,
    bool? onboardingCompleted,
    String? caregiverName,
    Map<String, int>? caregiverConfig,
    String? childName,
    Map<String, int>? childConfig,
  }) async {
    final payload = <String, dynamic>{};
    if (displayName != null) payload['displayName'] = displayName.trim();
    if (email != null) payload['email'] = email.trim();
    if (phone != null) payload['phone'] = phone.trim();
    if (password != null && password.isNotEmpty) payload['password'] = password;
    if (onboardingCompleted != null) {
      payload['onboardingCompleted'] = onboardingCompleted;
    }
    if (caregiverName != null) payload['caregiverName'] = caregiverName.trim();
    if (caregiverConfig != null) payload['caregiverConfig'] = caregiverConfig;
    if (childName != null) payload['childName'] = childName.trim();
    if (childConfig != null) payload['childConfig'] = childConfig;

    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/auth/profile',
        data: payload,
      );
      final userJson = Map<String, dynamic>.from(
        (response.data?['user'] as Map?) ?? const {},
      );
      return UserDto.fromJson(userJson);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<String> forgotPassword(String email) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/forgot-password',
        data: {'email': email.trim()},
      );
      return (response.data?['message'] as String?) ??
          'Si el correo existe, enviamos un enlace para restablecer tu contraseña.';
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  AuthException _mapError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map && data['error'] is String) {
      return AuthException(data['error'] as String, statusCode: status);
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const AuthException(
        'No pudimos conectar con el servidor. Verifica que la API esté activa (npm run api:dev).',
      );
    }
    return AuthException(
      'Ocurrió un error inesperado. Intenta de nuevo.',
      statusCode: status,
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider));
});
