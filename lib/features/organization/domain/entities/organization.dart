import 'package:equatable/equatable.dart';

class Organization extends Equatable {
  final String id;
  final String name;
  final String? slug;
  final String? role;

  const Organization({
    required this.id,
    required this.name,
    this.slug,
    this.role,
  });

  @override
  List<Object?> get props => [id, name, slug, role];
}
