import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/core/db/app_database.dart';
import 'package:immodesk_mobile/core/sync/pull_service.dart';
import 'package:immodesk_mobile/core/sync/sync_pull_dto.dart';
import 'package:immodesk_mobile/core/sync/sync_remote_data_source.dart';
import 'package:immodesk_mobile/features/leases/domain/entities/lease_summary.dart';
import 'package:immodesk_mobile/features/organizations/presentation/controllers/selected_organization_controller.dart';
import 'package:immodesk_mobile/shared/widgets/lease_picker_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/sync/sync_pull_fixtures.dart';

class _MockRemote extends Mock implements SyncRemoteDataSource {}

class _FakeSelectedOrganizationController
    extends SelectedOrganizationController {
  @override
  Future<String?> build() async => 'org-1';
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// Remplit la tournée comme en production : réponse fidèle au serveur
  /// passée par `PullService` (un bail résilié s'ajoute pour vérifier le
  /// filtre des baux actifs).
  Future<void> seedFromServer(WidgetTester tester) async {
    final _MockRemote remote = _MockRemote();
    final Map<String, dynamic> json = fullPullJson();
    (json['changed']['leases'] as List).add(
      leaseJson(
        '3f9bac30-4444-4b8e-8a5d-000000000009',
        unitId: unitA1,
        propertyId: propertyA,
        tenantId: tenantA,
        status: 'TERMINATED',
      ),
    );
    when(
      () => remote.pull(
        any(),
        since: any(named: 'since'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => SyncPullResult.fromJson(json));
    await tester.runAsync(() => PullService(db, remote).pullAndStore('org-1'));
  }

  Widget app() => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      selectedOrganizationControllerProvider.overrideWith(
        _FakeSelectedOrganizationController.new,
      ),
    ],
    child: MaterialApp(
      home: LeasePickerScreen(
        title: 'Choisir un lot',
        destinationPath: (LeaseSummary l) => '/x/${l.id}',
      ),
    ),
  );

  testWidgets(
    'liste les lots actifs de la tournée avec immeuble et locataire',
    (tester) async {
      await seedFromServer(tester);

      await tester.pumpWidget(app());
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }

      expect(find.byKey(const ValueKey('lease-picker-item-$leaseA')), findsOne);
      expect(find.byKey(const ValueKey('lease-picker-item-$leaseB')), findsOne);
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(find.text('A-101'), findsOne);
      expect(find.text('Résidence Les Manguiers — Mireille Okemba'), findsOne);
      expect(find.text('B-2'), findsOne);
      expect(find.text('Immeuble Bacongo — Sarl Kintélé'), findsOne);
    },
  );

  testWidgets('tournée vide : état vide sans erreur', (tester) async {
    await tester.pumpWidget(app());
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }

    expect(find.text('Aucun lot disponible'), findsOne);
  });
}
