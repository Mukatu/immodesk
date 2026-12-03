import 'sync_pull_finance_views.dart';
import 'sync_pull_views.dart';

export 'sync_pull_finance_views.dart';
export 'sync_pull_views.dart';

/// Clés de ressource du pull, identiques aux clés de `changed` côté serveur
/// et aux `resourceType` de `deleted` (`apps/api/.../sync-pull.service.ts`).
abstract final class SyncPullResource {
  static const String properties = 'properties';
  static const String units = 'units';
  static const String tenants = 'tenants';
  static const String leases = 'leases';
  static const String invoices = 'invoices';
  static const String cashReceipts = 'cashReceipts';
  static const String remittances = 'remittances';
}

/// Lignes modifiées renvoyées par `GET /v1/sync/pull` : vues allégées du
/// serveur (`sync-pull-mapper.ts`), jamais les entités complètes des écrans
/// en ligne. Les références entre ressources sont des identifiants à plat.
class SyncPullChanged {
  const SyncPullChanged({
    this.properties = const [],
    this.units = const [],
    this.tenants = const [],
    this.leases = const [],
    this.invoices = const [],
    this.cashReceipts = const [],
    this.remittances = const [],
  });

  final List<SyncPropertyView> properties;
  final List<SyncUnitView> units;
  final List<SyncTenantView> tenants;
  final List<SyncLeaseView> leases;
  final List<SyncInvoiceView> invoices;
  final List<SyncCashReceiptView> cashReceipts;
  final List<SyncRemittanceView> remittances;

  factory SyncPullChanged.fromJson(Map<String, dynamic> json) {
    List<T> parse<T>(String key, T Function(Map<String, dynamic>) fromJson) {
      final List<dynamic> raw = json[key] as List<dynamic>? ?? const [];
      return raw
          .map((dynamic e) => fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return SyncPullChanged(
      properties: parse(SyncPullResource.properties, SyncPropertyView.fromJson),
      units: parse(SyncPullResource.units, SyncUnitView.fromJson),
      tenants: parse(SyncPullResource.tenants, SyncTenantView.fromJson),
      leases: parse(SyncPullResource.leases, SyncLeaseView.fromJson),
      invoices: parse(SyncPullResource.invoices, SyncInvoiceView.fromJson),
      cashReceipts: parse(
        SyncPullResource.cashReceipts,
        SyncCashReceiptView.fromJson,
      ),
      remittances: parse(
        SyncPullResource.remittances,
        SyncRemittanceView.fromJson,
      ),
    );
  }
}

/// Une ligne de `deleted` : ressource sortie du périmètre ou supprimée
/// logiquement côté serveur (aujourd'hui uniquement `leases`, et seulement
/// pour un COLLECTOR en pull incrémental).
class SyncDeletedRef {
  const SyncDeletedRef({required this.resourceType, required this.id});

  final String resourceType;
  final String id;

  factory SyncDeletedRef.fromJson(Map<String, dynamic> json) {
    return SyncDeletedRef(
      resourceType: json['resourceType'] as String,
      id: json['id'] as String,
    );
  }
}

/// `SyncPullResult` du serveur (`sync-pull-types.ts`).
class SyncPullResult {
  const SyncPullResult({
    required this.serverTime,
    required this.nextCursor,
    required this.hasMore,
    required this.retentionHours,
    required this.changed,
    this.deleted = const [],
  });

  final String serverTime;
  final String nextCursor;
  final bool hasMore;
  final int retentionHours;
  final SyncPullChanged changed;
  final List<SyncDeletedRef> deleted;

  factory SyncPullResult.fromJson(Map<String, dynamic> json) {
    final List<dynamic> deletedRaw = json['deleted'] as List<dynamic>? ?? [];
    return SyncPullResult(
      serverTime: json['serverTime'] as String? ?? '',
      nextCursor: json['nextCursor'] as String? ?? '',
      hasMore: json['hasMore'] as bool? ?? false,
      retentionHours: (json['retentionHours'] as num?)?.toInt() ?? 72,
      changed: SyncPullChanged.fromJson(
        json['changed'] as Map<String, dynamic>? ?? const {},
      ),
      deleted: deletedRaw
          .map(
            (dynamic e) => SyncDeletedRef.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
