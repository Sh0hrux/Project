import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_app/core/router/app_routes.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/features/organization/domain/entities/organization.dart';
import 'package:startup_app/features/organization/domain/repositories/organization_repository.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';
import 'package:startup_app/features/organization/presentation/screens/organization_select_screen.dart';

class _FakeOrgRepository implements OrganizationRepository {
  static const _orgs = [
    Organization(id: 'org_1', name: 'TechCorp'),
    Organization(id: 'org_2', name: 'StartupHub'),
  ];

  @override
  Future<List<Organization>> getOrganizations() async => _orgs;

  @override
  Future<Organization> switchOrganization(String organizationId) async =>
      _orgs.firstWhere((o) => o.id == organizationId);
}

class _DelayedOrgStorage implements OrganizationStorage {
  Completer<void>? saveGate;
  bool shouldThrow = false;
  String? savedId;

  @override
  Future<void> saveOrganizationId(String organizationId) async {
    if (saveGate != null) {
      await saveGate!.future;
    }
    if (shouldThrow) {
      throw Exception('Storage xatosi');
    }
    savedId = organizationId;
  }

  @override
  Future<String?> getOrganizationId() async => savedId;

  @override
  Future<void> clear() async => savedId = null;
}

void main() {
  late OrganizationBloc orgBloc;

  tearDown(() {
    orgBloc.close();
  });

  testWidgets(
    '1. Tashkilot storage ga saqlanmaguncha Home ga o\'tilmaydi, saqlangach o\'tiladi',
    (tester) async {
      final storage = _DelayedOrgStorage()..saveGate = Completer<void>();
      orgBloc = OrganizationBloc(
        organizationRepository: _FakeOrgRepository(),
        organizationStorage: storage,
      );

      final router = GoRouter(
        initialLocation: AppRoutes.organization,
        routes: [
          GoRoute(
            path: AppRoutes.organization,
            builder: (_, _) => const OrganizationSelectScreen(),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('Bosh sahifa')),
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<OrganizationBloc>.value(
          value: orgBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      await tester.tap(find.byKey(const Key('org_item_org_1')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      // Storage hali tugamagan -> Home ga o'tmasligi kerak
      expect(find.text('Bosh sahifa'), findsNothing);
      expect(find.text('Tashkilotni tanlang'), findsOneWidget);

      // Storage tugaydi -> Home ga o'tadi
      storage.saveGate!.complete();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(storage.savedId, 'org_1');
      expect(find.text('Bosh sahifa'), findsOneWidget);
    },
  );

  testWidgets(
    '2. Tashkilotni saqlashda xatolik yuz bersa Home ga o\'tilmaydi va xato ko\'rinadi',
    (tester) async {
      final storage = _DelayedOrgStorage()..shouldThrow = true;
      orgBloc = OrganizationBloc(
        organizationRepository: _FakeOrgRepository(),
        organizationStorage: storage,
      );

      final router = GoRouter(
        initialLocation: AppRoutes.organization,
        routes: [
          GoRoute(
            path: AppRoutes.organization,
            builder: (_, _) => const OrganizationSelectScreen(),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('Bosh sahifa')),
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<OrganizationBloc>.value(
          value: orgBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      await tester.tap(find.byKey(const Key('org_item_org_1')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Bosh sahifa'), findsNothing);
      expect(find.text('Tashkilotni saqlashda xatolik yuz berdi'), findsOneWidget);
    },
  );
}
