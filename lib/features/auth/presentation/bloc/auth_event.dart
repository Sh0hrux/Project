import 'package:equatable/equatable.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class SessionCheckRequestedEvent extends AuthEvent {
  const SessionCheckRequestedEvent();
}

class CheckAuthStatusEvent extends SessionCheckRequestedEvent {
  const CheckAuthStatusEvent();
}

class LoginRequestedEvent extends AuthEvent {
  final String email;
  final String password;

  const LoginRequestedEvent({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];

  @override
  String toString() =>
      'LoginRequestedEvent(email: ${SensitiveDataMasker.mask}, password: ${SensitiveDataMasker.mask})';
}

class LogoutRequestedEvent extends AuthEvent {
  const LogoutRequestedEvent();
}
