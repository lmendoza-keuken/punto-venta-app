import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

part 'payment_card_type_admin_model.freezed.dart';
part 'payment_card_type_admin_model.g.dart';

@freezed
abstract class PaymentInstallmentAdminModel
    with _$PaymentInstallmentAdminModel {
  const PaymentInstallmentAdminModel._();

  const factory PaymentInstallmentAdminModel({
    @JsonKey(name: 'id') int? id,
    @JsonKey(name: 'quantity') required int quantity,
    @JsonKey(name: 'discount') double? discount,

    /// Interno y JSON: 1=lun…7=dom. Vacío = nunca.
    @JsonKey(
      name: 'discount_enabled_weekdays',
      includeIfNull: false,
      fromJson: weekdaysFromApi,
      toJson: weekdaysToApi,
    )
    List<int>? discountEnabledWeekdays,
  }) = _PaymentInstallmentAdminModel;

  factory PaymentInstallmentAdminModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentInstallmentAdminModelFromJson(json);

  factory PaymentInstallmentAdminModel.fromEntity(
    PaymentInstallmentAdmin entity,
  ) {
    return PaymentInstallmentAdminModel(
      id: entity.id,
      quantity: entity.quantity,
      discount: entity.discount,
      discountEnabledWeekdays: entity.discountEnabledWeekdays,
    );
  }

  PaymentInstallmentAdmin toEntity() {
    return PaymentInstallmentAdmin(
      id: id,
      quantity: quantity,
      discount: discount,
      discountEnabledWeekdays: discountEnabledWeekdays,
    );
  }

  /// Body de PUT v2: sin IDs.
  Map<String, dynamic> toPutJson() => {
    'quantity': quantity,
    'discount': discount ?? 0,
    'discount_enabled_weekdays': weekdaysToApi(
      discountEnabledWeekdays ?? kAllWeekdays,
    ),
  };
}

@freezed
abstract class PaymentCardTypeAdminModel with _$PaymentCardTypeAdminModel {
  const PaymentCardTypeAdminModel._();

  const factory PaymentCardTypeAdminModel({
    @JsonKey(name: 'id') int? id,
    @JsonKey(name: 'payment_method_id') int? paymentMethodId,
    @JsonKey(name: 'type') required String type,
    @JsonKey(name: 'description') String? description,
    @JsonKey(name: 'installments')
    List<PaymentInstallmentAdminModel>? installments,
  }) = _PaymentCardTypeAdminModel;

  factory PaymentCardTypeAdminModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentCardTypeAdminModelFromJson(json);

  factory PaymentCardTypeAdminModel.fromEntity(PaymentCardTypeAdmin entity) {
    return PaymentCardTypeAdminModel(
      id: entity.id,
      paymentMethodId: entity.paymentMethodId,
      type: entity.type,
      description: entity.description,
      installments: entity.installments
          .map(PaymentInstallmentAdminModel.fromEntity)
          .toList(),
    );
  }

  PaymentCardTypeAdmin toEntity({int? paymentMethodId}) {
    return PaymentCardTypeAdmin(
      id: id,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId ?? 0,
      type: type,
      description: description,
      installments: installments?.map((e) => e.toEntity()).toList() ?? const [],
    );
  }

  /// Body de PUT v2: sin IDs. `description` siempre va (required en back).
  Map<String, dynamic> toPutJson() {
    final trimmed = description?.trim() ?? '';
    return {
      'type': type,
      'description': trimmed.isEmpty ? type : trimmed,
      'installments': (installments ?? const [])
          .map((e) => e.toPutJson())
          .toList(),
    };
  }
}
