import 'package:equatable/equatable.dart';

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
}

class ResetProfileEvent extends ProfileEvent {
  const ResetProfileEvent();
}
