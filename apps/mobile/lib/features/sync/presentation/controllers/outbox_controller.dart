import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/sync/outbox_repository.dart';
import '../../../../core/sync/sync_providers.dart';

part 'outbox_controller.g.dart';

/// Actions de l'écran Outbox : nouvelle tentative manuelle, puis
/// déclenchement immédiat d'un cycle de synchronisation si le réseau est
/// disponible (`SyncCoordinator` ignore l'appel sans effet si hors ligne).
@riverpod
class OutboxController extends _$OutboxController {
  @override
  void build() {}

  /// Retourne `false` si l'élément est un conflit : seul un gestionnaire
  /// peut le résoudre depuis le dashboard, jamais depuis le mobile.
  Future<bool> retry(String clientRef) async {
    // Résolus avant l'await : le provider peut être libéré pendant l'attente
    // (appel via `ref.read` sans écoute), `ref` n'est plus utilisable ensuite.
    final OutboxRepository repository = ref.read(outboxRepositoryProvider);
    final SyncCoordinator coordinator = ref.read(
      syncCoordinatorProvider.notifier,
    );
    final bool accepted = await repository.retryFromScreen(clientRef);
    if (accepted) {
      unawaited(coordinator.triggerSync());
    }
    return accepted;
  }
}
