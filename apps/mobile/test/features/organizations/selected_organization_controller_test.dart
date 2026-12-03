import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/core/db/app_database.dart';
import 'package:immodesk_mobile/core/storage/app_settings_keys.dart';
import 'package:immodesk_mobile/features/organizations/presentation/controllers/selected_organization_controller.dart';

/// Base dont l'écriture dépasse un tour de boucle d'événements, comme le disque
/// réel : laisse le temps à un provider autoDispose d'être libéré.
class _SlowDatabase extends AppDatabase {
  _SlowDatabase() : super.forTesting(NativeDatabase.memory());

  @override
  Future<void> setSetting(String key, String value) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await super.setSetting(key, value);
  }

  @override
  Future<void> deleteSetting(String key) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await super.deleteSetting(key);
  }
}

/// Régression : l'écran « Choisir une organisation » appelle `select` via
/// `ref.read(...notifier)` sans écouter le provider. Il ne doit pas être
/// libéré pendant l'`await` de la persistance.
void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = _SlowDatabase();
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('select sans écoute du provider ne lève pas et persiste', () async {
    await container
        .read(selectedOrganizationControllerProvider.notifier)
        .select('org-1');

    expect(
      await db.getSetting(AppSettingsKeys.selectedOrganizationId),
      'org-1',
    );
    expect(
      await container.read(selectedOrganizationControllerProvider.future),
      'org-1',
    );
  });

  test('clear sans écoute du provider ne lève pas et efface', () async {
    await db.setSetting(AppSettingsKeys.selectedOrganizationId, 'org-1');

    await container
        .read(selectedOrganizationControllerProvider.notifier)
        .clear();

    expect(await db.getSetting(AppSettingsKeys.selectedOrganizationId), isNull);
    expect(
      await container.read(selectedOrganizationControllerProvider.future),
      isNull,
    );
  });
}
