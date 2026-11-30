import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_state.dart';

export 'auth_event.dart';
export 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;
  final SessionManager? sessionManager;
  final VoidCallback? onLoggedOut;

  bool _hasCheckedSession = false;
  bool _isLoggingOut = false;

  bool get hasCheckedSession => _hasCheckedSession;

  AuthBloc({
    required this.authRepository,
    this.sessionManager,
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

    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final user = await authRepository.getCurrentUser();
      if (user != null) {
        emit(state.copyWith(status: AuthStatus.authenticated, user: user));
      } else {
        emit(state.copyWith(status: AuthStatus.unauthenticated));
      }
    } catch (_) {
      emit(state.copyWith(status: AuthStatus.unauthenticated));
    }
  }

  Future<void> _onLoginRequested(
    LoginRequestedEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final user = await authRepository.login(
        email: event.email,
        password: event.password,
      );
      sessionManager?.bumpEpoch();
      emit(state.copyWith(status: AuthStatus.authenticated, user: user));
    } on Failure catch (e) {
      emit(state.copyWith(status: AuthStatus.failure, errorMessage: e.message));
    } catch (e) {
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
    try {
      emit(state.copyWith(status: AuthStatus.loading, clearError: true));
      sessionManager?.advanceEpoch('Foydalanuvchi tizimdan chiqdi');
      try {
        await authRepository.logout();
      } catch (_) {}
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
    }
  }
}
