import 'package:equatable/equatable.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class LoadProfileEvent extends ProfileEvent {
  const LoadProfileEvent();
}

class UpdateProfileEvent extends ProfileEvent {
  final String name;

  const UpdateProfileEvent({required this.name});

  @override
  List<Object?> get props => [name];

  @override
  String toString() => 'UpdateProfileEvent(name: ${SensitiveDataMasker.mask})';
}

class ResetProfileEvent extends ProfileEvent {
  const ResetProfileEvent();
}
