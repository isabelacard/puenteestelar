import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/token_storage.dart';
import '../../characters/providers/team_provider.dart';
import '../../progress/providers/progress_provider.dart';
import '../data/auth_repository.dart';

enum LoginStatus { authenticated, needsVerification, failed }

class LoginOutcome {
  const LoginOutcome({
    required this.status,
    this.email,
  });

  final LoginStatus status;
  final String? email;
}

class AuthState {
  const AuthState({
    this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.isAuthenticated,
    required this.onboardingCompleted,
    this.isLoading = false,
    this.isRestoringSession = false,
    this.hasCheckedSession = false,
    this.errorMessage,
    this.resetEmailSentTo,
    this.pendingVerificationEmail,
  });

  final String? userId;
  final String name;
  final String email;
  final String phone;
  final bool isAuthenticated;
  final bool onboardingCompleted;
  final bool isLoading;
  final bool isRestoringSession;
  final bool hasCheckedSession;
  final String? errorMessage;
  final String? resetEmailSentTo;
  final String? pendingVerificationEmail;

  factory AuthState.initial() => const AuthState(
        name: 'Molly',
        email: '',
        phone: '',
        isAuthenticated: false,
        onboardingCompleted: false,
        hasCheckedSession: false,
      );

  AuthState copyWith({
    String? userId,
    String? name,
    String? email,
    String? phone,
    bool? isAuthenticated,
    bool? onboardingCompleted,
    bool? isLoading,
    bool? isRestoringSession,
    bool? hasCheckedSession,
    String? errorMessage,
    bool clearError = false,
    String? resetEmailSentTo,
    String? pendingVerificationEmail,
    bool clearPendingVerification = false,
  }) {
    return AuthState(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      isLoading: isLoading ?? this.isLoading,
      isRestoringSession: isRestoringSession ?? this.isRestoringSession,
      hasCheckedSession: hasCheckedSession ?? this.hasCheckedSession,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      resetEmailSentTo: resetEmailSentTo ?? this.resetEmailSentTo,
      pendingVerificationEmail: clearPendingVerification
          ? null
          : (pendingVerificationEmail ?? this.pendingVerificationEmail),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => AuthState.initial();

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void _applyUser(UserDto user) {
    final previousUserId = state.userId;
    if (previousUserId != null && previousUserId != user.id) {
      ref.read(progressProvider.notifier).reset();
    }
    state = state.copyWith(
      userId: user.id,
      name: user.displayName,
      email: user.email,
      phone: user.phone,
      isAuthenticated: true,
      onboardingCompleted: user.onboardingCompleted,
      hasCheckedSession: true,
      clearError: true,
      clearPendingVerification: true,
    );
    ref.read(teamProvider.notifier).hydrateFromServer(
          caregiverName: user.caregiver.name,
          caregiverConfig: user.caregiver.config,
          childName: user.child.name,
          childConfig: user.child.config,
        );
  }

  Future<bool> restoreSession() async {
    if (state.hasCheckedSession || state.isRestoringSession) {
      return state.isAuthenticated;
    }

    final token = await ref.read(tokenStorageProvider).readToken();
    if (token == null || token.isEmpty) {
      state = state.copyWith(
        isAuthenticated: false,
        isRestoringSession: false,
        hasCheckedSession: true,
        clearError: true,
      );
      return false;
    }

    state = state.copyWith(isRestoringSession: true, clearError: true);
    try {
      final user = await ref.read(authRepositoryProvider).getMe();
      _applyUser(user);
      await ref.read(progressProvider.notifier).loadFromServer();
      state = state.copyWith(
        isRestoringSession: false,
        hasCheckedSession: true,
      );
      return true;
    } on AuthException catch (e) {
      if (e.statusCode == 401) {
        await ref.read(tokenStorageProvider).clearToken();
        ref.read(teamProvider.notifier).reset();
        ref.read(progressProvider.notifier).reset();
        state = AuthState.initial().copyWith(
          hasCheckedSession: true,
          errorMessage: 'Tu sesión expiró. Inicia sesión de nuevo.',
        );
      } else {
        state = state.copyWith(
          isAuthenticated: false,
          isRestoringSession: false,
          hasCheckedSession: true,
          errorMessage: e.message,
        );
      }
      return false;
    } catch (_) {
      state = state.copyWith(
        isAuthenticated: false,
        isRestoringSession: false,
        hasCheckedSession: true,
      );
      return false;
    }
  }

  Future<void> handleUnauthorized({String? message}) async {
    await ref.read(tokenStorageProvider).clearToken();
    ref.read(teamProvider.notifier).reset();
    ref.read(progressProvider.notifier).reset();
    state = AuthState.initial().copyWith(
      hasCheckedSession: true,
      errorMessage: message ?? 'Tu sesión expiró. Inicia sesión de nuevo.',
    );
  }

  Future<RegisterPendingDto?> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final pending = await ref.read(authRepositoryProvider).register(
            name: name,
            email: email,
            password: password,
            phone: phone,
          );
      state = state.copyWith(
        isLoading: false,
        pendingVerificationEmail: pending.email,
      );
      return pending;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    }
  }

  Future<bool> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await ref.read(authRepositoryProvider).verifyEmail(
            email: email,
            code: code,
          );
      await ref.read(tokenStorageProvider).saveToken(session.token);
      ref.read(progressProvider.notifier).reset();
      _applyUser(session.user);
      await ref.read(progressProvider.notifier).loadFromServer();
      state = state.copyWith(isLoading: false);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<OtpSentDto?> resendVerificationOtp(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res =
          await ref.read(authRepositoryProvider).resendVerification(email);
      state = state.copyWith(isLoading: false);
      return res;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    }
  }

  Future<LoginOutcome> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await ref.read(authRepositoryProvider).login(
            email: email,
            password: password,
          );
      await ref.read(tokenStorageProvider).saveToken(session.token);
      ref.read(progressProvider.notifier).reset();
      _applyUser(session.user);
      await ref.read(progressProvider.notifier).loadFromServer();
      state = state.copyWith(isLoading: false);
      return const LoginOutcome(status: LoginStatus.authenticated);
    } on AuthException catch (e) {
      if (e.code == 'EMAIL_NOT_VERIFIED') {
        final targetEmail = e.email ?? email.trim();
        state = state.copyWith(
          isLoading: false,
          pendingVerificationEmail: targetEmail,
          clearError: true,
        );
        return LoginOutcome(
          status: LoginStatus.needsVerification,
          email: targetEmail,
        );
      }
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return const LoginOutcome(status: LoginStatus.failed);
    }
  }

  Future<OtpSentDto?> sendPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await ref.read(authRepositoryProvider).forgotPassword(email);
      state = state.copyWith(
        isLoading: false,
        resetEmailSentTo: email.trim(),
      );
      return res;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    }
  }

  Future<String?> verifyResetOtp({
    required String email,
    required String code,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final resetToken = await ref.read(authRepositoryProvider).verifyResetOtp(
            email: email,
            code: code,
          );
      state = state.copyWith(isLoading: false);
      return resetToken;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    }
  }

  Future<String?> completePasswordReset({
    required String resetToken,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final message = await ref.read(authRepositoryProvider).resetPassword(
            resetToken: resetToken,
            newPassword: newPassword,
          );
      state = state.copyWith(isLoading: false);
      return message;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    }
  }

  Future<InvitationResultDto?> sendInvitation({
    required String email,
    String? recipientName,
    String? personalMessage,
  }) async {
    try {
      return await ref.read(authRepositoryProvider).sendInvitation(
            email: email,
            recipientName: recipientName,
            personalMessage: personalMessage,
          );
    } on AuthException catch (e) {
      if (e.statusCode == 401) {
        await handleUnauthorized();
      }
      rethrow;
    }
  }

  Future<bool> saveOnboardingTeam() async {
    final team = ref.read(teamProvider);
    if (!state.isAuthenticated) {
      await handleUnauthorized();
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await ref.read(authRepositoryProvider).updateProfile(
            displayName: team.caregiver.name,
            onboardingCompleted: true,
            caregiverName: team.caregiver.name,
            caregiverConfig: team.caregiver.toConfigJson(),
            childName: team.child.name,
            childConfig: team.child.toConfigJson(),
          );
      _applyUser(user);
      state = state.copyWith(isLoading: false);
      return true;
    } on AuthException catch (e) {
      if (e.statusCode == 401) {
        await handleUnauthorized();
        return false;
      }
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> syncTeamSilently() async {
    if (!state.isAuthenticated) return;
    final team = ref.read(teamProvider);
    try {
      await ref.read(authRepositoryProvider).updateProfile(
            caregiverName: team.caregiver.name,
            caregiverConfig: team.caregiver.toConfigJson(),
            childName: team.child.name,
            childConfig: team.child.toConfigJson(),
          );
    } on AuthException catch (e) {
      if (e.statusCode == 401) {
        await handleUnauthorized();
      }
    } catch (_) {
      // Non-blocking background sync for avatar customization taps.
    }
  }

  Future<bool> updateAccount({
    required String name,
    required String email,
    String? newPassword,
    required String phone,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final team = ref.read(teamProvider);
      final cleanName = name.trim().isEmpty ? team.caregiver.name : name.trim();
      final user = await ref.read(authRepositoryProvider).updateProfile(
            displayName: cleanName,
            email: email.trim(),
            phone: phone.trim(),
            password: (newPassword != null && newPassword.trim().isNotEmpty)
                ? newPassword
                : null,
            caregiverName: cleanName,
            caregiverConfig: team.caregiver.toConfigJson(),
            childName: team.child.name,
            childConfig: team.child.toConfigJson(),
          );
      _applyUser(user);
      state = state.copyWith(isLoading: false);
      return true;
    } on AuthException catch (e) {
      if (e.statusCode == 401) {
        await handleUnauthorized();
        return false;
      }
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(tokenStorageProvider).clearToken();
    ref.read(teamProvider.notifier).reset();
    ref.read(progressProvider.notifier).reset();
    state = AuthState.initial().copyWith(hasCheckedSession: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
