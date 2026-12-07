import 'package:equatable/equatable.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

class UserProfile extends Equatable {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final String? role;
  final String? department;
  final String? organizationName;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.role,
    this.department,
    this.organizationName,
  });

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? avatarUrl,
    String? role,
    String? department,
    String? organizationName,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      department: department ?? this.department,
      organizationName: organizationName ?? this.organizationName,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        avatarUrl,
        role,
        department,
        organizationName,
      ];

  @override
  String toString() =>
      'UserProfile(id: $id, name: ${SensitiveDataMasker.mask}, email: ${SensitiveDataMasker.mask})';
}
