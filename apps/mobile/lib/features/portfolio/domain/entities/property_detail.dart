import 'landlord_summary.dart';
import 'occupancy.dart';
import 'property_type.dart';
import 'unit.dart';

/// `PropertyDetail` du contrat de phase 1 : immeuble + bailleur + lots +
/// occupation. Parsing manuel (pas de `json_serializable`) car le type
/// combine plusieurs objets imbriqués de forme différente.
///
/// Réponse réelle de `GET /v1/properties/{id}` : champs plats de l'immeuble
/// (`landlordId`, pas d'objet `landlord`), plus `summary` (un
/// `PropertySummary` qui porte le bailleur), `units` et `occupancy`. Le
/// bailleur est donc lu dans `summary.landlord` ; un objet `landlord` à la
/// racine reste accepté en repli.
class PropertyDetail {
  const PropertyDetail({
    required this.id,
    this.code,
    required this.name,
    required this.propertyType,
    required this.addressLine,
    required this.district,
    required this.city,
    required this.landlord,
    required this.units,
    required this.occupancy,
  });

  final String id;
  final String? code;
  final String name;
  final PropertyType propertyType;
  final String addressLine;
  final String district;
  final String city;
  final LandlordSummary landlord;
  final List<Unit> units;
  final Occupancy occupancy;

  factory PropertyDetail.fromJson(Map<String, dynamic> json) {
    final Object? summary = json['summary'];
    final Object? landlordJson =
        json['landlord'] ??
        (summary is Map<String, dynamic> ? summary['landlord'] : null);
    if (landlordJson is! Map<String, dynamic>) {
      throw const FormatException('Bailleur absent de la fiche immeuble');
    }
    return PropertyDetail(
      id: json['id'] as String,
      code: json['code'] as String?,
      name: json['name'] as String,
      propertyType: $enumDecode(_propertyTypeByApiValue, json['propertyType']),
      addressLine: json['addressLine'] as String? ?? '',
      district: json['district'] as String? ?? '',
      city: json['city'] as String? ?? '',
      landlord: LandlordSummary.fromJson(landlordJson),
      units: (json['units'] as List<dynamic>? ?? const [])
          .map((dynamic e) => Unit.fromJson(e as Map<String, dynamic>))
          .toList(),
      occupancy: Occupancy.fromJson(json['occupancy'] as Map<String, dynamic>),
    );
  }
}

const Map<String, PropertyType> _propertyTypeByApiValue = {
  'HOUSE': PropertyType.house,
  'VILLA': PropertyType.villa,
  'APARTMENT_BUILDING': PropertyType.apartmentBuilding,
  'COMPOUND': PropertyType.compound,
  'COMMERCIAL_BUILDING': PropertyType.commercialBuilding,
  'MIXED_USE': PropertyType.mixedUse,
  'LAND': PropertyType.land,
  'WAREHOUSE': PropertyType.warehouse,
  'OTHER': PropertyType.other,
};

T $enumDecode<T>(Map<String, T> byApiValue, Object? apiValue) {
  final T? value = byApiValue[apiValue];
  if (value == null) {
    throw FormatException('Valeur inconnue: $apiValue');
  }
  return value;
}
