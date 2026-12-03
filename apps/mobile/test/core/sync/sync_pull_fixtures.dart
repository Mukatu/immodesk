// Réponses de `GET /v1/sync/pull` copiées de ce que construit le serveur
// (apps/api/src/modules/mobile-sync/application/sync-pull-mapper.ts et
// sync-pull.service.ts) : vues allégées, identifiants à plat, montants en
// nombres, champs nullables du mapper (`district`, `primaryPhone`,
// `collectorUserId`, `leaseId` du reçu) à null. Ne pas les réécrire d'après
// les types du mobile.

const String propertyA = '0b9c0a62-1111-4c1e-9a51-000000000001';
const String propertyB = '0b9c0a62-1111-4c1e-9a51-000000000002';
const String unitA1 = '1d6f7a10-2222-4f0b-8c3e-000000000001';
const String unitB1 = '1d6f7a10-2222-4f0b-8c3e-000000000002';
const String tenantA = '2e8a9b20-3333-4a7d-9b4f-000000000001';
const String tenantB = '2e8a9b20-3333-4a7d-9b4f-000000000002';
const String leaseA = '3f9bac30-4444-4b8e-8a5d-000000000001';
const String leaseB = '3f9bac30-4444-4b8e-8a5d-000000000002';
const String collectorId = '4a0cbd40-5555-4c9f-9b6e-000000000001';

/// `toPropertySummary` : `district` nullable.
Map<String, dynamic> propertyJson(String id, String name, {String? district}) =>
    {
      'id': id,
      'name': name,
      'addressLine': 'Avenue de la Paix',
      'district': district,
      'updatedAt': '2026-11-02T08:15:00.000Z',
    };

/// `toUnitSummary`.
Map<String, dynamic> unitJson(String id, String propertyId, String code) => {
  'id': id,
  'propertyId': propertyId,
  'code': code,
  'status': 'OCCUPIED',
  'updatedAt': '2026-11-02T08:15:00.000Z',
};

/// `toTenantSummary` : `displayName` calculé, `primaryPhone` nullable.
Map<String, dynamic> tenantJson(String id, String name, {String? phone}) => {
  'id': id,
  'displayName': name,
  'primaryPhone': phone,
  'updatedAt': '2026-11-02T08:15:00.000Z',
};

/// `toLeaseSummary` : références à plat, montants `toJsonAmount` (nombres).
Map<String, dynamic> leaseJson(
  String id, {
  required String unitId,
  required String propertyId,
  required String tenantId,
  String status = 'ACTIVE',
  String? collectorUserId,
}) => {
  'id': id,
  'unitId': unitId,
  'propertyId': propertyId,
  'primaryTenantId': tenantId,
  'reference': 'BAIL-$id'.substring(0, 12),
  'status': status,
  'rentAmount': 150000,
  'chargesAmount': 0,
  'collectorUserId': collectorUserId,
  'updatedAt': '2026-11-02T08:15:00.000Z',
};

/// `toInvoiceSummary` : `dueDate` en date seule.
Map<String, dynamic> invoiceJson(String id, String leaseId, String tenantId) =>
    {
      'id': id,
      'leaseId': leaseId,
      'tenantId': tenantId,
      'invoiceNumber': 'FAC-2026-0042',
      'status': 'ISSUED',
      'totalAmount': 150000,
      'paidAmount': 0,
      'balanceAmount': 150000,
      'dueDate': '2026-11-05',
      'updatedAt': '2026-11-02T08:15:00.000Z',
    };

/// `toCashReceiptSummary` : `leaseId` nullable.
Map<String, dynamic> cashReceiptJson(String id, String tenantId) => {
  'id': id,
  'leaseId': null,
  'tenantId': tenantId,
  'receiptNumber': 'REC-2026-0007',
  'status': 'ISSUED',
  'amount': 50000,
  'receivedAt': '2026-11-02T09:00:00.000Z',
  'updatedAt': '2026-11-02T09:00:00.000Z',
};

/// `toRemittanceSummary`.
Map<String, dynamic> remittanceJson(String id) => {
  'id': id,
  'reference': 'REM-2026-0003',
  'status': 'OPEN',
  'declaredAmount': 0,
  'receiptsCount': 1,
  'updatedAt': '2026-11-02T09:00:00.000Z',
};

/// Enveloppe `SyncPullResult` de `SyncPullService.pull`.
Map<String, dynamic> pullJson({
  String nextCursor = 'cursor-1',
  bool hasMore = false,
  List<Map<String, dynamic>> properties = const [],
  List<Map<String, dynamic>> units = const [],
  List<Map<String, dynamic>> tenants = const [],
  List<Map<String, dynamic>> leases = const [],
  List<Map<String, dynamic>> invoices = const [],
  List<Map<String, dynamic>> cashReceipts = const [],
  List<Map<String, dynamic>> remittances = const [],
  List<Map<String, dynamic>> deleted = const [],
}) => {
  'serverTime': '2026-11-02T10:00:00.000Z',
  'nextCursor': nextCursor,
  'hasMore': hasMore,
  'retentionHours': 72,
  'changed': {
    'properties': properties,
    'units': units,
    'tenants': tenants,
    'leases': leases,
    'invoices': invoices,
    'cashReceipts': cashReceipts,
    'remittances': remittances,
  },
  'deleted': deleted,
};

/// Premier pull complet : deux baux de la tournée et tout leur entourage.
Map<String, dynamic> fullPullJson() => pullJson(
  properties: [
    propertyJson(propertyA, 'Résidence Les Manguiers'),
    propertyJson(propertyB, 'Immeuble Bacongo', district: 'Bacongo'),
  ],
  units: [
    unitJson(unitA1, propertyA, 'A-101'),
    unitJson(unitB1, propertyB, 'B-2'),
  ],
  tenants: [
    tenantJson(tenantA, 'Mireille Okemba', phone: '+242061234567'),
    tenantJson(tenantB, 'Sarl Kintélé'),
  ],
  leases: [
    leaseJson(
      leaseA,
      unitId: unitA1,
      propertyId: propertyA,
      tenantId: tenantA,
      collectorUserId: collectorId,
    ),
    leaseJson(leaseB, unitId: unitB1, propertyId: propertyB, tenantId: tenantB),
  ],
  invoices: [
    invoiceJson('5b1d0001-0000-4000-8000-000000000001', leaseA, tenantA),
  ],
  cashReceipts: [
    cashReceiptJson('6c2e0001-0000-4000-8000-000000000001', tenantA),
  ],
  remittances: [remittanceJson('7d3f0001-0000-4000-8000-000000000001')],
);
