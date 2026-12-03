import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/cash_receipt_result.dart';
import '../../domain/entities/invoice_summary.dart';

/// Appels HTTP bruts pour les factures (`GET /v1/invoices`), en lecture
/// seule côté mobile en phase 3. `X-Organization-Id` requis, comme pour le
/// portefeuille et les baux.
///
/// Le serveur plafonne `limit` à 100 (au-delà : 422) : on lit donc les pages
/// successives via `pageInfo.nextCursor`.
class CollectionRemoteDataSource {
  CollectionRemoteDataSource(this._dio);

  final Dio _dio;

  /// Garde-fou contre une boucle de curseur (100 x 50 = 5 000 factures).
  static const int _maxPages = 50;

  Options _orgHeaders(String organizationId) =>
      Options(headers: <String, String>{'X-Organization-Id': organizationId});

  Future<List<InvoiceSummary>> fetchInvoices(String organizationId) async {
    try {
      final List<InvoiceSummary> invoices = [];
      String? cursor;
      for (int page = 0; page < _maxPages; page++) {
        final Response<dynamic> response = await _dio.get<dynamic>(
          '/invoices',
          queryParameters: <String, dynamic>{'limit': 100, 'cursor': ?cursor},
          options: _orgHeaders(organizationId),
        );
        final Map<String, dynamic> data = response.data as Map<String, dynamic>;
        final List<dynamic> items = data['items'] as List<dynamic>? ?? const [];
        invoices.addAll(
          items.map(
            (dynamic e) => InvoiceSummary.fromJson(e as Map<String, dynamic>),
          ),
        );
        cursor =
            (data['pageInfo'] as Map<String, dynamic>?)?['nextCursor']
                as String?;
        if (cursor == null) break;
      }
      return invoices;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CashReceiptResult> createCashReceipt(
    String organizationId,
    Map<String, dynamic> body,
  ) async {
    try {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '/cash-receipts',
        data: body,
        options: _orgHeaders(organizationId),
      );
      return CashReceiptResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> sendCashReceipt(
    String organizationId,
    String cashReceiptId,
  ) async {
    try {
      await _dio.post<dynamic>(
        '/cash-receipts/$cashReceiptId/send',
        options: _orgHeaders(organizationId),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
