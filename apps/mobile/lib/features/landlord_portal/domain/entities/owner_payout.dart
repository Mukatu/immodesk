import 'package:freezed_annotation/freezed_annotation.dart';

import 'payment_method.dart';
import 'payout_status.dart';

part 'owner_payout.freezed.dart';
part 'owner_payout.g.dart';

/// `Payout` du contrat de phase 7, tel que renvoyé par
/// `GET /v1/portal/payouts`.
@freezed
abstract class OwnerPayout with _$OwnerPayout {
  const factory OwnerPayout({
    required String id,
    required String reference,
    required PayoutStatus status,
    required PaymentMethod method,
    required int amount,
    required int netAmount,
    String? paidAt,
  }) = _OwnerPayout;

  factory OwnerPayout.fromJson(Map<String, dynamic> json) =>
      _$OwnerPayoutFromJson(json);
}

/// Le reversement perçu le plus récent (par date de paiement, sinon par
/// date planifiée), `null` si aucun.
/// Le serveur trie les reversements par `created_at` décroissant : le premier
/// est le plus récent, y compris s'il est encore en attente (sans `paidAt`).
OwnerPayout? mostRecentPayout(List<OwnerPayout> payouts) =>
    payouts.isEmpty ? null : payouts.first;
