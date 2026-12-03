/// Vues allégées du pull, fidèles champ pour champ à
/// `apps/api/src/modules/mobile-sync/domain/sync-pull-types.ts` et
/// `application/sync-pull-mapper.ts` (montants en nombres entiers XAF,
/// dates ISO 8601, champs nullables du serveur nullables ici).
///
/// `toJson` produit exactement la même forme : c'est le `payload` stocké
/// dans `SyncPullRecords`, relu par [fromJson].
abstract class SyncPullView {
  const SyncPullView();

  String get id;
  Map<String, dynamic> toJson();
}

int syncPullAmount(Object? value) => (value as num).toInt();

class SyncPropertyView extends SyncPullView {
  const SyncPropertyView({
    required this.id,
    required this.name,
    required this.addressLine,
    this.district,
    required this.updatedAt,
  });

  @override
  final String id;
  final String name;
  final String addressLine;
  final String? district;
  final String updatedAt;

  factory SyncPropertyView.fromJson(Map<String, dynamic> json) =>
      SyncPropertyView(
        id: json['id'] as String,
        name: json['name'] as String,
        addressLine: json['addressLine'] as String,
        district: json['district'] as String?,
        updatedAt: json['updatedAt'] as String,
      );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'addressLine': addressLine,
    'district': district,
    'updatedAt': updatedAt,
  };
}

class SyncUnitView extends SyncPullView {
  const SyncUnitView({
    required this.id,
    required this.propertyId,
    required this.code,
    required this.status,
    required this.updatedAt,
  });

  @override
  final String id;
  final String propertyId;
  final String code;
  final String status;
  final String updatedAt;

  factory SyncUnitView.fromJson(Map<String, dynamic> json) => SyncUnitView(
    id: json['id'] as String,
    propertyId: json['propertyId'] as String,
    code: json['code'] as String,
    status: json['status'] as String,
    updatedAt: json['updatedAt'] as String,
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'propertyId': propertyId,
    'code': code,
    'status': status,
    'updatedAt': updatedAt,
  };
}

class SyncTenantView extends SyncPullView {
  const SyncTenantView({
    required this.id,
    required this.displayName,
    this.primaryPhone,
    required this.updatedAt,
  });

  @override
  final String id;
  final String displayName;
  final String? primaryPhone;
  final String updatedAt;

  factory SyncTenantView.fromJson(Map<String, dynamic> json) => SyncTenantView(
    id: json['id'] as String,
    displayName: json['displayName'] as String,
    primaryPhone: json['primaryPhone'] as String?,
    updatedAt: json['updatedAt'] as String,
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'primaryPhone': primaryPhone,
    'updatedAt': updatedAt,
  };
}

class SyncLeaseView extends SyncPullView {
  const SyncLeaseView({
    required this.id,
    required this.unitId,
    required this.propertyId,
    required this.primaryTenantId,
    required this.reference,
    required this.status,
    required this.rentAmount,
    required this.chargesAmount,
    this.collectorUserId,
    required this.updatedAt,
  });

  @override
  final String id;
  final String unitId;
  final String propertyId;
  final String primaryTenantId;
  final String reference;
  final String status;
  final int rentAmount;
  final int chargesAmount;
  final String? collectorUserId;
  final String updatedAt;

  factory SyncLeaseView.fromJson(Map<String, dynamic> json) => SyncLeaseView(
    id: json['id'] as String,
    unitId: json['unitId'] as String,
    propertyId: json['propertyId'] as String,
    primaryTenantId: json['primaryTenantId'] as String,
    reference: json['reference'] as String,
    status: json['status'] as String,
    rentAmount: syncPullAmount(json['rentAmount']),
    chargesAmount: syncPullAmount(json['chargesAmount']),
    collectorUserId: json['collectorUserId'] as String?,
    updatedAt: json['updatedAt'] as String,
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'unitId': unitId,
    'propertyId': propertyId,
    'primaryTenantId': primaryTenantId,
    'reference': reference,
    'status': status,
    'rentAmount': rentAmount,
    'chargesAmount': chargesAmount,
    'collectorUserId': collectorUserId,
    'updatedAt': updatedAt,
  };
}
