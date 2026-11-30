import 'package:equatable/equatable.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

abstract class ForgotPasswordEvent extends Equatable {
  const ForgotPasswordEvent();

  @override
  List<Object?> get props => [];
}

class SendResetCodeEvent extends ForgotPasswordEvent {
  final String email;

  const SendResetCodeEvent({required this.email});

  @override
  List<Object?> get props => [email];

  @override
  String toString() => 'SendResetCodeEvent(email: ${SensitiveDataMasker.mask})';
}

class VerifyResetCodeEvent extends ForgotPasswordEvent {
  final String code;

  const VerifyResetCodeEvent({required this.code});

  @override
  List<Object?> get props => [code];

  @override
  String toString() => 'VerifyResetCodeEvent(code: ${SensitiveDataMasker.mask})';
}

class ResetPasswordSubmittedEvent extends ForgotPasswordEvent {
  final String newPassword;

  const ResetPasswordSubmittedEvent({required this.newPassword});

  @override
  List<Object?> get props => [newPassword];

  @override
  String toString() =>
      'ResetPasswordSubmittedEvent(newPassword: ${SensitiveDataMasker.mask})';
}

class ResetForgotPasswordFlowEvent extends ForgotPasswordEvent {
  const ResetForgotPasswordFlowEvent();
}
