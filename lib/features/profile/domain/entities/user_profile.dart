import 'package:equatable/equatable.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

class UserProfile extends Equatable {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
  });

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? avatarUrl,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  @override
  List<Object?> get props => [id, name, email, avatarUrl];

  @override
  String toString() =>
      'UserProfile(id: $id, name: ${SensitiveDataMasker.mask}, email: ${SensitiveDataMasker.mask})';
}
