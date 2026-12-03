import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/app_database.dart';
import '../storage/app_settings_keys.dart';
import 'sync_pull_dto.dart';
import 'sync_pull_snapshot.dart';
import 'sync_remote_data_source.dart';

part 'pull_service.g.dart';

/// Préchargement de la tournée du démarcheur (`GET /v1/sync/pull`) dans
/// `SyncPullRecords`, et purge des données de référence après
/// `retentionHours` sans synchronisation réussie (épic 5.A).
///
/// - Pull **complet** (sans `since`) : remplace toute la tournée de
///   l'organisation. Déclenché au premier pull, quand le dernier complet date
///   de plus de [fullRefreshInterval], ou quand un incrémental laisse un bail
///   dont le lot, l'immeuble ou le locataire manque au cache (le serveur ne
///   renvoie en incrémental que les lignes modifiées depuis `since` : un bail
///   nouvellement affecté arrive sans son lot inchangé).
/// - Pull **incrémental** : upsert des lignes reçues, suppression des seuls
///   identifiants de `deleted`.
/// - `hasMore` : le serveur avance le curseur à l'heure de la requête même
///   quand il a tronqué la réponse ; le curseur n'est donc pas conservé et le
///   pull suivant repart de zéro.
///
/// La purge ne touche **jamais** l'`outbox`.
class PullService {
  PullService(this._db, this._remote, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final SyncRemoteDataSource _remote;
  final DateTime Function() _clock;

  /// Taille de page demandée : le maximum accepté par le serveur.
  static const int pullLimit = 1000;

  /// Un incrémental ne retire ni les factures soldées ni les remises closes
  /// (le serveur ne renvoie que les ouvertes) : un pull complet périodique
  /// réaligne la tournée.
  static const Duration fullRefreshInterval = Duration(hours: 6);

  Future<SyncPullResult> pullAndStore(String organizationId) async {
    final String cursorKey = AppSettingsKeys.syncPullCursorFor(organizationId);
    final String fullAtKey = AppSettingsKeys.syncPullLastFullAtFor(
      organizationId,
    );
    final DateTime? lastFull = DateTime.tryParse(
      await _db.getSetting(fullAtKey) ?? '',
    );
    String? cursor = await _db.getSetting(cursorKey);
    if (lastFull == null ||
        _clock().difference(lastFull) > fullRefreshInterval) {
      cursor = null;
    }

    SyncPullResult result = await _remote.pull(
      organizationId,
      since: cursor,
      limit: pullLimit,
    );
    bool full = cursor == null;
    if (full) {
      await _db.replaceSyncPullRecords(
        organizationId,
        _rows(organizationId, result),
      );
    } else {
      await _db.applySyncPullDelta(
        organizationId,
        upserts: _rows(organizationId, result),
        deletions: result.deleted
            .map((d) => (resourceType: d.resourceType, id: d.id))
            .toList(),
      );
      final SyncPullSnapshot snapshot = await SyncPullSnapshot.load(
        _db,
        organizationId,
      );
      if (snapshot.danglingLeaseIds.isNotEmpty) {
        result = await _remote.pull(organizationId, limit: pullLimit);
        full = true;
        await _db.replaceSyncPullRecords(
          organizationId,
          _rows(organizationId, result),
        );
      }
    }

    final String now = _clock().toIso8601String();
    if (result.hasMore) {
      await _db.deleteSetting(cursorKey);
    } else {
      await _db.setSetting(cursorKey, result.nextCursor);
      if (full) await _db.setSetting(fullAtKey, now);
    }
    await _db.setSetting(AppSettingsKeys.syncLastPulledAt, now);
    return result;
  }

  List<SyncPullRecordRow> _rows(String organizationId, SyncPullResult result) {
    final SyncPullChanged c = result.changed;
    final DateTime cachedAt = _clock();
    SyncPullRecordRow row(String resourceType, SyncPullView view) =>
        SyncPullRecordRow(
          organizationId: organizationId,
          resourceType: resourceType,
          id: view.id,
          payload: jsonEncode(view.toJson()),
          cachedAt: cachedAt,
        );
    return [
      for (final v in c.properties) row(SyncPullResource.properties, v),
      for (final v in c.units) row(SyncPullResource.units, v),
      for (final v in c.tenants) row(SyncPullResource.tenants, v),
      for (final v in c.leases) row(SyncPullResource.leases, v),
      for (final v in c.invoices) row(SyncPullResource.invoices, v),
      for (final v in c.cashReceipts) row(SyncPullResource.cashReceipts, v),
      for (final v in c.remittances) row(SyncPullResource.remittances, v),
    ];
  }

  /// Date de la dernière copie locale réussie (bandeau « Données du … »).
  Future<DateTime?> lastPulledAt() async {
    final String? raw = await _db.getSetting(AppSettingsKeys.syncLastPulledAt);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  /// Purge les référentiels si la dernière synchronisation réussie remonte
  /// à plus de `retentionHours`. Ne touche jamais l'outbox.
  Future<bool> purgeIfStale(String organizationId, int retentionHours) async {
    final DateTime? last = await lastPulledAt();
    if (last == null) return false;
    final bool stale =
        _clock().difference(last) > Duration(hours: retentionHours);
    if (stale) {
      await _db.purgeReferenceData(organizationId);
      await _db.deleteSetting(
        AppSettingsKeys.syncPullCursorFor(organizationId),
      );
      await _db.deleteSetting(
        AppSettingsKeys.syncPullLastFullAtFor(organizationId),
      );
      await _db.deleteSetting(AppSettingsKeys.syncLastPulledAt);
    }
    return stale;
  }
}

@riverpod
PullService pullService(Ref ref) {
  return PullService(
    ref.watch(appDatabaseProvider),
    ref.watch(syncRemoteDataSourceProvider),
  );
}
