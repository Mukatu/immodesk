import 'package:freezed_annotation/freezed_annotation.dart';

part 'receipt_summary.freezed.dart';
part 'receipt_summary.g.dart';

/// Quittance telle que renvoyée par `GET /v1/portal/receipts`
/// (`toPortalReceiptView`, `landlord-portal/application/portal-views.ts`).
/// Le serveur ne sert ni locataire, ni lot, ni URL de téléchargement : seul
/// `documentId` référence le PDF, sans route portail pour le récupérer.
@freezed
abstract class ReceiptSummary with _$ReceiptSummary {
  const factory ReceiptSummary({
    required String id,
    required String receiptNumber,
    required String issueDate,
    required int amount,
    String? status,
    String? documentId,
  }) = _ReceiptSummary;

  factory ReceiptSummary.fromJson(Map<String, dynamic> json) =>
      _$ReceiptSummaryFromJson(json);
}
