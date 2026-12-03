import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/features/collection/data/datasources/collection_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

/// Facture telle que construite par `toInvoiceSummary` côté API
/// (apps/api/src/modules/billing/application/invoice-views.ts) : montants
/// en entiers JSON, `invoiceNumber`, `reference` et `graceUntilDate`
/// nullables.
Map<String, dynamic> _invoice(String id) => {
  'id': id,
  'invoiceNumber': null,
  'status': 'ISSUED',
  'lease': {'id': 'lease-1', 'reference': null},
  'tenant': {
    'id': 'tenant-1',
    'displayName': 'Alice Ndongo',
    'primaryPhone': '+242066000002',
  },
  'unit': {'id': 'unit-1', 'code': 'A01'},
  'property': {'id': 'prop-1', 'name': 'Résidence Malonga'},
  'periodStart': '2026-01-01',
  'periodEnd': '2026-01-31',
  'dueDate': '2026-01-05',
  'graceUntilDate': null,
  'totalAmount': 60000,
  'paidAmount': 0,
  'balanceAmount': 60000,
};

Response<dynamic> _page(List<Map<String, dynamic>> items, String? nextCursor) =>
    Response<dynamic>(
      requestOptions: RequestOptions(path: '/invoices'),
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
    'GET /invoices : limit <= 100 (plafond serveur) et suit le curseur',
    () async {
      final _MockDio dio = _MockDio();
      final List<Map<String, dynamic>> queries = [];
      when(
        () => dio.get<dynamic>(
          '/invoices',
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((invocation) async {
        final Map<String, dynamic> q =
            invocation.namedArguments[#queryParameters] as Map<String, dynamic>;
        queries.add(Map<String, dynamic>.from(q));
        return q['cursor'] == null
            ? _page([_invoice('inv-1')], 'c2')
            : _page([_invoice('inv-2')], null);
      });

      final items = await CollectionRemoteDataSource(
        dio,
      ).fetchInvoices('org-1');

      expect(items.map((i) => i.id), ['inv-1', 'inv-2']);
      expect(queries, hasLength(2));
      for (final q in queries) {
        expect(q['limit'] as int, lessThanOrEqualTo(100));
      }
      expect(queries[1]['cursor'], 'c2');
    },
  );
}
