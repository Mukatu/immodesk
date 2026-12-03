// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receipt_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ReceiptSummary _$ReceiptSummaryFromJson(Map<String, dynamic> json) =>
    _ReceiptSummary(
      id: json['id'] as String,
      receiptNumber: json['receiptNumber'] as String,
      issueDate: json['issueDate'] as String,
      amount: (json['amount'] as num).toInt(),
      status: json['status'] as String?,
      documentId: json['documentId'] as String?,
    );

Map<String, dynamic> _$ReceiptSummaryToJson(_ReceiptSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'receiptNumber': instance.receiptNumber,
      'issueDate': instance.issueDate,
      'amount': instance.amount,
      'status': instance.status,
      'documentId': instance.documentId,
    };
