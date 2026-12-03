// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'receipt_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ReceiptSummary {

 String get id; String get receiptNumber; String get issueDate; int get amount; String? get status; String? get documentId;
/// Create a copy of ReceiptSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReceiptSummaryCopyWith<ReceiptSummary> get copyWith => _$ReceiptSummaryCopyWithImpl<ReceiptSummary>(this as ReceiptSummary, _$identity);

  /// Serializes this ReceiptSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReceiptSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.receiptNumber, receiptNumber) || other.receiptNumber == receiptNumber)&&(identical(other.issueDate, issueDate) || other.issueDate == issueDate)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.status, status) || other.status == status)&&(identical(other.documentId, documentId) || other.documentId == documentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,receiptNumber,issueDate,amount,status,documentId);

@override
String toString() {
  return 'ReceiptSummary(id: $id, receiptNumber: $receiptNumber, issueDate: $issueDate, amount: $amount, status: $status, documentId: $documentId)';
}


}

/// @nodoc
abstract mixin class $ReceiptSummaryCopyWith<$Res>  {
  factory $ReceiptSummaryCopyWith(ReceiptSummary value, $Res Function(ReceiptSummary) _then) = _$ReceiptSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String receiptNumber, String issueDate, int amount, String? status, String? documentId
});




}
/// @nodoc
class _$ReceiptSummaryCopyWithImpl<$Res>
    implements $ReceiptSummaryCopyWith<$Res> {
  _$ReceiptSummaryCopyWithImpl(this._self, this._then);

  final ReceiptSummary _self;
  final $Res Function(ReceiptSummary) _then;

/// Create a copy of ReceiptSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? receiptNumber = null,Object? issueDate = null,Object? amount = null,Object? status = freezed,Object? documentId = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,receiptNumber: null == receiptNumber ? _self.receiptNumber : receiptNumber // ignore: cast_nullable_to_non_nullable
as String,issueDate: null == issueDate ? _self.issueDate : issueDate // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,documentId: freezed == documentId ? _self.documentId : documentId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ReceiptSummary].
extension ReceiptSummaryPatterns on ReceiptSummary {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReceiptSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReceiptSummary() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReceiptSummary value)  $default,){
final _that = this;
switch (_that) {
case _ReceiptSummary():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReceiptSummary value)?  $default,){
final _that = this;
switch (_that) {
case _ReceiptSummary() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String receiptNumber,  String issueDate,  int amount,  String? status,  String? documentId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReceiptSummary() when $default != null:
return $default(_that.id,_that.receiptNumber,_that.issueDate,_that.amount,_that.status,_that.documentId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String receiptNumber,  String issueDate,  int amount,  String? status,  String? documentId)  $default,) {final _that = this;
switch (_that) {
case _ReceiptSummary():
return $default(_that.id,_that.receiptNumber,_that.issueDate,_that.amount,_that.status,_that.documentId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String receiptNumber,  String issueDate,  int amount,  String? status,  String? documentId)?  $default,) {final _that = this;
switch (_that) {
case _ReceiptSummary() when $default != null:
return $default(_that.id,_that.receiptNumber,_that.issueDate,_that.amount,_that.status,_that.documentId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReceiptSummary implements ReceiptSummary {
  const _ReceiptSummary({required this.id, required this.receiptNumber, required this.issueDate, required this.amount, this.status, this.documentId});
  factory _ReceiptSummary.fromJson(Map<String, dynamic> json) => _$ReceiptSummaryFromJson(json);

@override final  String id;
@override final  String receiptNumber;
@override final  String issueDate;
@override final  int amount;
@override final  String? status;
@override final  String? documentId;

/// Create a copy of ReceiptSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReceiptSummaryCopyWith<_ReceiptSummary> get copyWith => __$ReceiptSummaryCopyWithImpl<_ReceiptSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReceiptSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReceiptSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.receiptNumber, receiptNumber) || other.receiptNumber == receiptNumber)&&(identical(other.issueDate, issueDate) || other.issueDate == issueDate)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.status, status) || other.status == status)&&(identical(other.documentId, documentId) || other.documentId == documentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,receiptNumber,issueDate,amount,status,documentId);

@override
String toString() {
  return 'ReceiptSummary(id: $id, receiptNumber: $receiptNumber, issueDate: $issueDate, amount: $amount, status: $status, documentId: $documentId)';
}


}

/// @nodoc
abstract mixin class _$ReceiptSummaryCopyWith<$Res> implements $ReceiptSummaryCopyWith<$Res> {
  factory _$ReceiptSummaryCopyWith(_ReceiptSummary value, $Res Function(_ReceiptSummary) _then) = __$ReceiptSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String receiptNumber, String issueDate, int amount, String? status, String? documentId
});




}
/// @nodoc
class __$ReceiptSummaryCopyWithImpl<$Res>
    implements _$ReceiptSummaryCopyWith<$Res> {
  __$ReceiptSummaryCopyWithImpl(this._self, this._then);

  final _ReceiptSummary _self;
  final $Res Function(_ReceiptSummary) _then;

/// Create a copy of ReceiptSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? receiptNumber = null,Object? issueDate = null,Object? amount = null,Object? status = freezed,Object? documentId = freezed,}) {
  return _then(_ReceiptSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,receiptNumber: null == receiptNumber ? _self.receiptNumber : receiptNumber // ignore: cast_nullable_to_non_nullable
as String,issueDate: null == issueDate ? _self.issueDate : issueDate // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,documentId: freezed == documentId ? _self.documentId : documentId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
