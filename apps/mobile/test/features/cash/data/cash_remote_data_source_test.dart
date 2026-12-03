import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/features/cash/data/datasources/cash_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

/// Reçu tel que construit par `toCashReceiptSummary` côté API
/// (apps/api/src/modules/cash/application/cash-receipt-views.ts).
Map<String, dynamic> _receipt(String id) => {
  'id': id,
  'receiptNumber': 'CASH-1-1-0001',
  'status': 'ISSUED',
  'amount': 60000,
  'receivedAt': '2026-01-05T10:00:00.000Z',
  'tenant': {'id': 'tenant-1', 'displayName': 'Alice Ndongo'},
  'collectorUserId': 'user-1',
  'collectorName': 'Alphonse Ngoma',
  'remittanceId': null,
  'paymentId': null,
};

Response<dynamic> _page(List<Map<String, dynamic>> items, String? nextCursor) =>
    Response<dynamic>(
      requestOptions: RequestOptions(path: '/cash-receipts'),
      data: {
        'items': items,
        'pageInfo': {
          'nextCursor': nextCursor,
          'hasNextPage': nextCursor != null,
          'limit': 100,
        },
      },
    );

void main() {
  test(
    'GET /cash-receipts : limit <= 100 (plafond serveur) et suit le curseur',
    () async {
      final _MockDio dio = _MockDio();
      final List<Map<String, dynamic>> queries = [];
      when(
        () => dio.get<dynamic>(
          '/cash-receipts',
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((invocation) async {
        final Map<String, dynamic> q =
            invocation.namedArguments[#queryParameters] as Map<String, dynamic>;
        queries.add(Map<String, dynamic>.from(q));
        return q['cursor'] == null
            ? _page([_receipt('r-1')], 'c2')
            : _page([_receipt('r-2')], null);
      });

      final items = await CashRemoteDataSource(dio).fetchCashReceipts('org-1');

      expect(items.map((r) => r.id), ['r-1', 'r-2']);
      expect(queries, hasLength(2));
      for (final q in queries) {
        expect(q['limit'] as int, lessThanOrEqualTo(100));
      }
      expect(queries[1]['cursor'], 'c2');
    },
  );
}
