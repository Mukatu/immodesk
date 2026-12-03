import 'dart:convert';

import '../../features/leases/domain/entities/lease_status.dart';
import '../../features/leases/domain/entities/lease_summary.dart';
import '../db/app_database.dart';
import 'sync_pull_dto.dart';

/// Lecture de la tournée mise en cache (`SyncPullRecords`) : décode les vues
/// du serveur et reconstitue par jointure ce dont les écrans hors ligne ont
/// besoin (bail → lot, immeuble, locataire). Une référence absente du cache
/// ne fait jamais planter : la ligne est simplement écartée et signalée par
/// [danglingLeaseIds] (le `PullService` relance alors un pull complet).
class SyncPullSnapshot {
  SyncPullSnapshot._({
    required this.properties,
    required this.units,
    required this.tenants,
    required this.leases,
    required this.invoices,
    required this.cashReceipts,
    required this.remittances,
  });

  final Map<String, SyncPropertyView> properties;
  final Map<String, SyncUnitView> units;
  final Map<String, SyncTenantView> tenants;
  final Map<String, SyncLeaseView> leases;
  final Map<String, SyncInvoiceView> invoices;
  final Map<String, SyncCashReceiptView> cashReceipts;
  final Map<String, SyncRemittanceView> remittances;

  static Future<SyncPullSnapshot> load(
    AppDatabase db,
    String organizationId,
  ) async {
    final List<SyncPullRecordRow> rows = await db.getSyncPullRecords(
      organizationId,
    );
    Map<String, T> decode<T extends SyncPullView>(
      String resourceType,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      final Map<String, T> out = {};
      for (final row in rows.where((r) => r.resourceType == resourceType)) {
        out[row.id] = fromJson(jsonDecode(row.payload) as Map<String, dynamic>);
      }
      return out;
    }

    return SyncPullSnapshot._(
      properties: decode(
        SyncPullResource.properties,
        SyncPropertyView.fromJson,
      ),
      units: decode(SyncPullResource.units, SyncUnitView.fromJson),
      tenants: decode(SyncPullResource.tenants, SyncTenantView.fromJson),
      leases: decode(SyncPullResource.leases, SyncLeaseView.fromJson),
      invoices: decode(SyncPullResource.invoices, SyncInvoiceView.fromJson),
      cashReceipts: decode(
        SyncPullResource.cashReceipts,
        SyncCashReceiptView.fromJson,
      ),
      remittances: decode(
        SyncPullResource.remittances,
        SyncRemittanceView.fromJson,
      ),
    );
  }

  /// Baux dont le lot, l'immeuble ou le locataire manque au cache.
  Set<String> get danglingLeaseIds => {
    for (final lease in leases.values)
      if (!units.containsKey(lease.unitId) ||
          !properties.containsKey(lease.propertyId) ||
          !tenants.containsKey(lease.primaryTenantId))
        lease.id,
  };

  /// Baux de la tournée reconstitués en [LeaseSummary] (sélecteur de lot de
  /// l'état des lieux et du relevé de compteur), triés par immeuble puis lot.
  /// Écarte les baux incomplets (référence absente) ou au statut inconnu.
  ///
  /// La vue du pull ne porte ni date de début ni jour d'échéance : ces champs
  /// du résumé restent vides (`startDate` = '', `paymentDueDay` = 0) et ne
  /// doivent pas être affichés depuis cette source.
  List<LeaseSummary> leaseSummaries() {
    final List<LeaseSummary> out = [];
    for (final lease in leases.values) {
      final SyncUnitView? unit = units[lease.unitId];
      final SyncPropertyView? property = properties[lease.propertyId];
      final SyncTenantView? tenant = tenants[lease.primaryTenantId];
      if (unit == null || property == null || tenant == null) continue;
      final LeaseStatus status;
      try {
        status = leaseStatusFromApiValue(lease.status);
      } on FormatException {
        continue;
      }
      out.add(
        LeaseSummary(
          id: lease.id,
          reference: lease.reference,
          status: status,
          unit: LeaseUnitRef(id: unit.id, code: unit.code),
          property: LeasePropertyRef(id: property.id, name: property.name),
          tenant: LeaseTenantRef(
            id: tenant.id,
            displayName: tenant.displayName,
            primaryPhone: tenant.primaryPhone ?? '',
          ),
          startDate: '',
          rentAmount: lease.rentAmount,
          chargesAmount: lease.chargesAmount,
          paymentDueDay: 0,
        ),
      );
    }
    out.sort((a, b) {
      final int byProperty = a.property.name.compareTo(b.property.name);
      return byProperty != 0 ? byProperty : a.unit.code.compareTo(b.unit.code);
    });
    return out;
  }
}
