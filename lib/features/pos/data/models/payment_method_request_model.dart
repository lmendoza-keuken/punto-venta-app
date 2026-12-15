import 'package:freezed_annotation/freezed_annotation.dart';

part 'payment_method_request_model.freezed.dart';
part 'payment_method_request_model.g.dart';

@freezed
abstract class PaymentMethodRequestModel with _$PaymentMethodRequestModel {
  const PaymentMethodRequestModel._();

  const factory PaymentMethodRequestModel({
    @JsonKey(name: 'id') int? id,
    @JsonKey(name: 'amount') double? amount,
    @JsonKey(name: 'details') PaymentMethodDetailRequest? details,
  }) = _PaymentMethodRequestModel;

  factory PaymentMethodRequestModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodRequestModelFromJson(json);

  /// % del medio (`>0` desc., `<0` recargo). Vive en `details`.
  double? get discount => details?.discount;

  /// `footer` | `itemInline` | `itemLevel`. Vive en `details`.
  String? get discountMode => details?.discountMode;

  /// Marca elegida (`visa`, …). Vive en `details`.
  String? get cardType => details?.cardType;

  /// Cuotas elegidas. Vive en `details`.
  int? get installments => details?.installments;
}

@freezed
abstract class PaymentMethodDetailRequest with _$PaymentMethodDetailRequest {
  const PaymentMethodDetailRequest._();

  const factory PaymentMethodDetailRequest({
    @JsonKey(name: 'account_owner', includeIfNull: false) String? accountOwner,
    @JsonKey(name: 'bank_id', includeIfNull: false) String? bankId,
    @JsonKey(name: 'check_number', includeIfNull: false) String? checkNumber,
    @JsonKey(name: 'transfer_id', includeIfNull: false) String? transferId,
    @JsonKey(name: 'verification_id', includeIfNull: false)
    String? verificationId,
    @JsonKey(name: 'order_id', includeIfNull: false) String? orderId,

    /// % del medio (`>0` desc., `<0` recargo).
    @JsonKey(name: 'discount', includeIfNull: false) double? discount,

    /// Cómo se muestra el desc./recargo en ticket:
    /// `footer` | `itemInline` | `itemLevel`.
    @JsonKey(name: 'discountMode', includeIfNull: false) String? discountMode,

    /// Marca elegida (`visa`, `mastercard`, …). Solo débito/crédito.
    @JsonKey(name: 'card_type', includeIfNull: false) String? cardType,

    /// Cantidad de cuotas elegida.
    @JsonKey(name: 'installments', includeIfNull: false) int? installments,
  }) = _PaymentMethodDetailRequest;

  factory PaymentMethodDetailRequest.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodDetailRequestFromJson(json);
}
