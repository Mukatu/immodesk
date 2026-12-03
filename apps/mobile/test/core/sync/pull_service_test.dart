import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/core/db/app_database.dart';
import 'package:immodesk_mobile/core/storage/app_settings_keys.dart';
import 'package:immodesk_mobile/core/sync/pull_service.dart';
import 'package:immodesk_mobile/core/sync/sync_pull_dto.dart';
import 'package:immodesk_mobile/core/sync/sync_pull_snapshot.dart';
import 'package:immodesk_mobile/core/sync/sync_remote_data_source.dart';
import 'package:immodesk_mobile/features/leases/domain/entities/lease_status.dart';
import 'package:mocktail/mocktail.dart';

import 'sync_pull_fixtures.dart';

class _MockRemote extends Mock implements SyncRemoteDataSource {}

const String org = 'org-1';

void main() {
  late AppDatabase db;
  late _MockRemote remote;
  late DateTime now;
  late PullService service;
  final List<String?> sinces = [];

  void answer(List<Map<String, dynamic>> responses) {
    final queue = List.of(responses);
    when(
      () => remote.pull(
        any(),
        since: any(named: 'since'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((inv) async {
      sinces.add(inv.namedArguments[#since] as String?);
      return SyncPullResult.fromJson(queue.removeAt(0));
    });
  }

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    remote = _MockRemote();
    now = DateTime.utc(2026, 11, 2, 10);
    sinces.clear();
    service = PullService(db, remote, clock: () => now);
  });

  tearDown(() => db.close());

  Future<SyncPullSnapshot> snapshot() => SyncPullSnapshot.load(db, org);

  test('décode la réponse du serveur (vues allégées, nullables à null)', () {
    final result = SyncPullResult.fromJson(fullPullJson());
    expect(result.changed.properties.first.district, isNull);
    expect(result.changed.tenants.last.primaryPhone, isNull);
    expect(result.changed.leases.last.collectorUserId, isNull);
    expect(result.changed.leases.first.unitId, unitA1);
    expect(result.changed.invoices.single.leaseId, leaseA);
    expect(result.changed.cashReceipts.single.leaseId, isNull);
    expect(result.changed.remittances.single.receiptsCount, 1);
  });

  test('premier pull complet : toute la tournée, baux reconstitués', () async {
    answer([fullPullJson()]);

    await service.pullAndStore(org);

    expect(sinces, [null]);
    final s = await snapshot();
    expect(s.leases.keys, containsAll([leaseA, leaseB]));
    expect(s.invoices, hasLength(1));
    expect(s.cashReceipts, hasLength(1));
    expect(s.remittances, hasLength(1));
    final summaries = s.leaseSummaries();
    expect(summaries.map((l) => l.unit.code), ['B-2', 'A-101']);
    final a = summaries.firstWhere((l) => l.id == leaseA);
    expect(a.property.name, 'Résidence Les Manguiers');
    expect(a.tenant.displayName, 'Mireille Okemba');
    expect(a.status, LeaseStatus.active);
    expect(
      await db.getSetting(AppSettingsKeys.syncPullCursorFor(org)),
      'cursor-1',
    );
  });

  test('pull incrémental : upsert des lignes reçues, retrait des seuls '
      'identifiants de deleted, le reste est conservé', () async {
    answer([
      fullPullJson(),
      pullJson(
        nextCursor: 'cursor-2',
        units: [unitJson(unitA1, propertyA, 'A-101 bis')],
        deleted: [
          {'resourceType': 'leases', 'id': leaseB},
        ],
      ),
    ]);

    await service.pullAndStore(org);
    now = now.add(const Duration(minutes: 30));
    await service.pullAndStore(org);

    expect(sinces, [null, 'cursor-1']);
    final s = await snapshot();
    expect(s.leases.keys, [leaseA]);
    expect(s.units[unitA1]!.code, 'A-101 bis');
    expect(s.properties, hasLength(2));
    expect(s.tenants, hasLength(2));
    expect(s.invoices, hasLength(1));
    expect(s.leaseSummaries().single.unit.code, 'A-101 bis');
    expect(
      await db.getSetting(AppSettingsKeys.syncPullCursorFor(org)),
      'cursor-2',
    );
  });

  test(
    'un bail reçu sans son lot en incrémental relance un pull complet',
    () async {
      const String leaseC = '3f9bac30-4444-4b8e-8a5d-000000000003';
      const String unitC = '1d6f7a10-2222-4f0b-8c3e-000000000003';
      final Map<String, dynamic> leaseCJson = leaseJson(
        leaseC,
        unitId: unitC,
        propertyId: propertyA,
        tenantId: tenantA,
      );
      final Map<String, dynamic> full = fullPullJson();
      final Map<String, dynamic> refreshed = pullJson(
        nextCursor: 'cursor-3',
        properties: [propertyJson(propertyA, 'Résidence Les Manguiers')],
        units: [
          unitJson(unitA1, propertyA, 'A-101'),
          unitJson(unitC, propertyA, 'C-1'),
        ],
        tenants: [tenantJson(tenantA, 'Mireille Okemba')],
        leases: [
          leaseJson(
            leaseA,
            unitId: unitA1,
            propertyId: propertyA,
            tenantId: tenantA,
          ),
          leaseCJson,
        ],
      );
      answer([
        full,
        pullJson(nextCursor: 'cursor-2', leases: [leaseCJson]),
        refreshed,
      ]);

      await service.pullAndStore(org);
      await service.pullAndStore(org);

      expect(sinces, [null, 'cursor-1', null]);
      final s = await snapshot();
      expect(s.danglingLeaseIds, isEmpty);
      expect(s.leases.keys, unorderedEquals([leaseA, leaseC]));
      expect(s.leaseSummaries().map((l) => l.unit.code), ['A-101', 'C-1']);
    },
  );

  test('pull complet périodique au-delà de fullRefreshInterval', () async {
    answer([fullPullJson(), fullPullJson()]);

    await service.pullAndStore(org);
    now = now.add(PullService.fullRefreshInterval + const Duration(minutes: 1));
    await service.pullAndStore(org);

    expect(sinces, [null, null]);
  });

  test(
    'hasMore : le curseur n’est pas conservé, le pull suivant est complet',
    () async {
      answer([fullPullJson()..['hasMore'] = true, fullPullJson()]);

      await service.pullAndStore(org);
      await service.pullAndStore(org);

      expect(sinces, [null, null]);
    },
  );

  test('le curseur est propre à chaque organisation', () async {
    answer([fullPullJson(), fullPullJson()]);

    await service.pullAndStore(org);
    await service.pullAndStore('org-2');

    expect(sinces, [null, null]);
    expect((await SyncPullSnapshot.load(db, 'org-2')).leases, hasLength(2));
  });

  test('le pull ne touche pas aux caches des écrans en ligne', () async {
    await db.replaceCachedProperties(org, [
      CachedPropertyRow(
        id: 'prop-en-ligne',
        organizationId: org,
        name: 'Immeuble consulté en ligne',
        city: 'Brazzaville',
        payload: '{}',
        cachedAt: now,
      ),
    ]);
    answer([fullPullJson()]);

    await service.pullAndStore(org);

    expect((await db.getCachedProperties(org)).single.id, 'prop-en-ligne');
  });

  test('la purge efface la tournée et ses curseurs', () async {
    answer([fullPullJson()]);
    await service.pullAndStore(org);
    now = now.add(const Duration(hours: 80));

    expect(await service.purgeIfStale(org, 72), isTrue);

    expect((await snapshot()).leases, isEmpty);
    expect(await db.getSetting(AppSettingsKeys.syncPullCursorFor(org)), isNull);
  });
}
