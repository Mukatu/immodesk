import 'sync_pull_views.dart';

/// Factures ouvertes, reçus de caisse et remises du pull, fidèles à
/// `sync-pull-mapper.ts` (`toInvoiceSummary`, `toCashReceiptSummary`,
/// `toRemittanceSummary`) : identifiants à plat, montants entiers XAF.
class SyncInvoiceView extends SyncPullView {
  const SyncInvoiceView({
    required this.id,
    required this.leaseId,
    required this.tenantId,
    required this.invoiceNumber,
    required this.status,
    required this.totalAmount,
    required this.paidAmount,
    required this.balanceAmount,
    required this.dueDate,
    required this.updatedAt,
  });

  @override
  final String id;
  final String leaseId;
  final String tenantId;
  final String invoiceNumber;
  final String status;
  final int totalAmount;
  final int paidAmount;
  final int balanceAmount;

  /// Date seule `YYYY-MM-DD`.
  final String dueDate;
  final String updatedAt;

  factory SyncInvoiceView.fromJson(Map<String, dynamic> json) =>
      SyncInvoiceView(
        id: json['id'] as String,
        leaseId: json['leaseId'] as String,
        tenantId: json['tenantId'] as String,
        invoiceNumber: json['invoiceNumber'] as String,
        status: json['status'] as String,
        totalAmount: syncPullAmount(json['totalAmount']),
        paidAmount: syncPullAmount(json['paidAmount']),
        balanceAmount: syncPullAmount(json['balanceAmount']),
        dueDate: json['dueDate'] as String,
        updatedAt: json['updatedAt'] as String,
      );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'leaseId': leaseId,
    'tenantId': tenantId,
    'invoiceNumber': invoiceNumber,
    'status': status,
    'totalAmount': totalAmount,
    'paidAmount': paidAmount,
    'balanceAmount': balanceAmount,
    'dueDate': dueDate,
    'updatedAt': updatedAt,
  };
}

class SyncCashReceiptView extends SyncPullView {
  const SyncCashReceiptView({
    required this.id,
    this.leaseId,
    required this.tenantId,
    required this.receiptNumber,
    required this.status,
    required this.amount,
    required this.receivedAt,
    required this.updatedAt,
  });

  @override
  final String id;
  final String? leaseId;
  final String tenantId;
  final String receiptNumber;
  final String status;
  final int amount;
  final String receivedAt;
  final String updatedAt;

  factory SyncCashReceiptView.fromJson(Map<String, dynamic> json) =>
      SyncCashReceiptView(
        id: json['id'] as String,
        leaseId: json['leaseId'] as String?,
        tenantId: json['tenantId'] as String,
        receiptNumber: json['receiptNumber'] as String,
        status: json['status'] as String,
        amount: syncPullAmount(json['amount']),
        receivedAt: json['receivedAt'] as String,
        updatedAt: json['updatedAt'] as String,
      );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'leaseId': leaseId,
    'tenantId': tenantId,
    'receiptNumber': receiptNumber,
    'status': status,
    'amount': amount,
    'receivedAt': receivedAt,
    'updatedAt': updatedAt,
  };
}

class SyncRemittanceView extends SyncPullView {
  const SyncRemittanceView({
    required this.id,
    required this.reference,
    required this.status,
    required this.declaredAmount,
    required this.receiptsCount,
    required this.updatedAt,
  });

  @override
  final String id;
  final String reference;
  final String status;
  final int declaredAmount;
  final int receiptsCount;
  final String updatedAt;

  factory SyncRemittanceView.fromJson(Map<String, dynamic> json) =>
      SyncRemittanceView(
        id: json['id'] as String,
        reference: json['reference'] as String,
        status: json['status'] as String,
        declaredAmount: syncPullAmount(json['declaredAmount']),
        receiptsCount: (json['receiptsCount'] as num).toInt(),
        updatedAt: json['updatedAt'] as String,
      );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'reference': reference,
    'status': status,
    'declaredAmount': declaredAmount,
    'receiptsCount': receiptsCount,
    'updatedAt': updatedAt,
  };
}
