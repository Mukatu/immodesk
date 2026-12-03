import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/features/landlord_portal/domain/entities/owner_payout.dart';
import 'package:immodesk_mobile/features/landlord_portal/domain/entities/payment_method.dart';
import 'package:immodesk_mobile/features/landlord_portal/domain/entities/payout_status.dart';

// Forme réelle de `toPortalPayoutView` (landlord-portal/application/portal-views.ts).
const Map<String, dynamic> _payoutJson = {
  'id': 'payout-1',
  'reference': 'REV-202608-0001',
  'status': 'PAID',
  'method': 'BANK_TRANSFER',
  'amount': 390000,
  'netAmount': 388000,
  'paidAt': '2026-09-12T09:00:00.000Z',
};

void main() {
  group('OwnerPayout', () {
    test('fromJson lit le contrat de phase 7', () {
      final OwnerPayout payout = OwnerPayout.fromJson(_payoutJson);
      expect(payout.reference, 'REV-202608-0001');
      expect(payout.status, PayoutStatus.paid);
      expect(payout.method, PaymentMethod.bankTransfer);
      expect(payout.netAmount, 388000);
      expect(payout.netAmount, isA<int>());
    });

    test('un reversement en attente (sans paidAt) se lit sans erreur', () {
      final Map<String, dynamic> json = {..._payoutJson, 'paidAt': null}
        ..['status'] = 'PENDING';
      final OwnerPayout payout = OwnerPayout.fromJson(json);
      expect(payout.paidAt, isNull);
      expect(payout.status, PayoutStatus.pending);
    });
  });

  group('mostRecentPayout', () {
    test(
      'retient le premier élément : le serveur trie par created_at DESC',
      () {
        final OwnerPayout pending = OwnerPayout.fromJson({
          ..._payoutJson,
          'id': 'pending-recent',
          'status': 'PENDING',
          'paidAt': null,
        });
        final OwnerPayout paid = OwnerPayout.fromJson(_payoutJson);
        expect(mostRecentPayout([pending, paid])?.id, 'pending-recent');
      },
    );

    test('retourne null sur une liste vide', () {
      expect(mostRecentPayout(const []), isNull);
    });
  });
}
