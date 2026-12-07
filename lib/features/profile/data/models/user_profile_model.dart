import 'package:startup_app/features/profile/domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.name,
    required super.email,
    super.avatarUrl,
    super.role,
    super.department,
    super.organizationName,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : json;
    final orgMap = json['organization'] is Map<String, dynamic>
        ? json['organization'] as Map<String, dynamic>
        : null;
    final membershipMap = json['membership'] is Map<String, dynamic>
        ? json['membership'] as Map<String, dynamic>
        : null;

    return UserProfileModel(
      id: userMap['id']?.toString() ?? '',
      name: userMap['name']?.toString() ?? '',
      email: userMap['email']?.toString() ?? '',
      avatarUrl: userMap['avatar_url']?.toString(),
      role: orgMap?['role']?.toString(),
      department: membershipMap?['dept']?.toString(),
      organizationName: orgMap?['name']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (role != null) 'role': role,
      if (department != null) 'department': department,
      if (organizationName != null) 'organization_name': organizationName,
    };
  }
}
