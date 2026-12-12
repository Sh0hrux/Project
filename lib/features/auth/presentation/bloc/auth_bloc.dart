import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_state.dart';

export 'auth_event.dart';
export 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;
  final SessionManager? sessionManager;
  final TokenStorage? tokenStorage;
  final OrganizationStorage? organizationStorage;
  final VoidCallback? onLoggedOut;

  bool _hasCheckedSession = false;
  bool _isLoggingOut = false;
  int _operationId = 0;
  Completer<void>? _logoutCompleter;

  bool get hasCheckedSession => _hasCheckedSession;

  AuthBloc({
    required this.authRepository,
    this.sessionManager,
    this.tokenStorage,
    this.organizationStorage,
    this.onLoggedOut,
  }) : super(const AuthState()) {
    on<SessionCheckRequestedEvent>(_onCheckAuthStatus);
    on<LoginRequestedEvent>(_onLoginRequested);
    on<LogoutRequestedEvent>(_onLogoutRequested);
  }

  Future<void> _onCheckAuthStatus(
    SessionCheckRequestedEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (_hasCheckedSession) {
      return;
    }
    _hasCheckedSession = true;

    final opId = ++_operationId;
    final startEpoch = sessionManager?.epoch;
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final user = await authRepository.getCurrentUser();
      if (_isOperationSuperseded(opId, startEpoch)) {
        return;
      }
      if (user != null) {
        emit(state.copyWith(status: AuthStatus.authenticated, user: user));
      } else {
        emit(state.copyWith(status: AuthStatus.unauthenticated));
      }
    } catch (_) {
      if (_isOperationSuperseded(opId, startEpoch)) {
        return;
      }
      emit(state.copyWith(status: AuthStatus.unauthenticated));
    }
  }

  Future<void> _onLoginRequested(
    LoginRequestedEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (_logoutCompleter != null) {
      await _logoutCompleter!.future;
    }

    final opId = ++_operationId;
    final startEpoch = sessionManager?.epoch;
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final user = await authRepository.login(
        email: event.email,
        password: event.password,
      );

      if (_isOperationSuperseded(opId, startEpoch)) {
        await _discardConcurrentLoginSession();
        return;
      }

      sessionManager?.bumpEpoch();
      emit(state.copyWith(status: AuthStatus.authenticated, user: user));
    } on Failure catch (e) {
      if (_isOperationSuperseded(opId, startEpoch)) {
        return;
      }
      emit(state.copyWith(status: AuthStatus.failure, errorMessage: e.message));
    } catch (_) {
      if (_isOperationSuperseded(opId, startEpoch)) {
        return;
      }
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: "Kutilmagan xatolik yuz berdi",
        ),
      );
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequestedEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (_isLoggingOut || state.status == AuthStatus.unauthenticated) {
      return;
    }

    _isLoggingOut = true;
    ++_operationId;
    final completer = Completer<void>();
    _logoutCompleter = completer;
    try {
      emit(state.copyWith(status: AuthStatus.loading, clearError: true));
      sessionManager?.advanceEpoch('Foydalanuvchi tizimdan chiqdi');
      try {
        await authRepository.logout();
      } catch (_) {}
      await tokenStorage?.clear();
      await organizationStorage?.clear();
      onLoggedOut?.call();
      emit(
        const AuthState(
          status: AuthStatus.unauthenticated,
          user: null,
          errorMessage: null,
        ),
      );
    } finally {
      _isLoggingOut = false;
      _logoutCompleter = null;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  bool _isOperationSuperseded(int opId, int? startEpoch) {
    if (_isLoggingOut || opId != _operationId) {
      return true;
    }
    if (startEpoch != null &&
        sessionManager != null &&
        sessionManager!.epoch != startEpoch) {
      return true;
    }
    return false;
  }

  Future<void> _discardConcurrentLoginSession() async {
    try {
      await authRepository.logout();
    } catch (_) {}
    await tokenStorage?.clear();
    await organizationStorage?.clear();
  }
}
