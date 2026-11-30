import 'package:equatable/equatable.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

class UserEntity extends Equatable {
  final String id;
  final String email;
  final String? name;

  const UserEntity({
    required this.id,
    required this.email,
    this.name,
  });

  @override
  List<Object?> get props => [id, email, name];

  @override
  String toString() =>
      'UserEntity(id: $id, email: ${SensitiveDataMasker.mask}, name: ${name == null ? null : SensitiveDataMasker.mask})';
}
