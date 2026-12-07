import 'package:startup_app/core/error/exceptions.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/features/organization/data/models/organization_model.dart';

abstract class OrganizationRemoteDataSource {
  Future<List<OrganizationModel>> getOrganizations();
  Future<OrganizationModel> switchOrganization(String organizationId);
}

class OrganizationRemoteDataSourceImpl implements OrganizationRemoteDataSource {
  final DioClient client;

  OrganizationRemoteDataSourceImpl({required this.client});

  @override
  Future<List<OrganizationModel>> getOrganizations() async {
    final response = await client.get(ApiEndpoints.organizations);
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(OrganizationModel.fromJson)
          .toList();
    }
    if (data is Map<String, dynamic> && data['data'] is List) {
      return (data['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map(OrganizationModel.fromJson)
          .toList();
    }
    throw const ServerException(
      message: "Tashkilotlar ro'yxati noto'g'ri formatda",
    );
  }

  @override
  Future<OrganizationModel> switchOrganization(String organizationId) async {
    final parsedId = int.tryParse(organizationId) ?? organizationId;
    final response = await client.post(
      ApiEndpoints.switchOrganization,
      data: {'organization_id': parsedId},
    );
    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final data = raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
      final orgJson = data['organization'] is Map<String, dynamic>
          ? data['organization'] as Map<String, dynamic>
          : data;
      final org = OrganizationModel.fromJson(orgJson);
      if (org.id.isNotEmpty) {
        return org;
      }
    }
    throw const ServerException(
      message: "Tashkilot almashtirish javobi noto'g'ri formatda",
    );
  }
}

class MockOrganizationRemoteDataSourceImpl
    implements OrganizationRemoteDataSource {
  static const List<OrganizationModel> _mockOrgs = [
    OrganizationModel(
      id: 'org_1',
      name: 'AI Ops',
      slug: 'ai-ops',
      role: 'admin',
    ),
    OrganizationModel(
      id: 'org_2',
      name: 'Beta Savdo',
      slug: 'beta-savdo',
      role: 'manager',
    ),
    OrganizationModel(
      id: 'org_3',
      name: 'FinSolutions',
      slug: 'fin-solutions',
      role: 'employee',
    ),
  ];

  @override
  Future<List<OrganizationModel>> getOrganizations() async {
    return _mockOrgs;
  }

  @override
  Future<OrganizationModel> switchOrganization(String organizationId) async {
    for (final org in _mockOrgs) {
      if (org.id == organizationId) {
        return org;
      }
    }
    throw const ServerException(
      message: "So'ralgan tashkilot topilmadi",
      statusCode: 404,
    );
  }
}
