import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/data/models/payment_card_type_admin_model.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

part 'payment_methods_config_model.freezed.dart';
part 'payment_methods_config_model.g.dart';

@freezed
abstract class PaymentMethodsConfigModel with _$PaymentMethodsConfigModel {
  const PaymentMethodsConfigModel._();

  const factory PaymentMethodsConfigModel({
    @JsonKey(
      name: 'payment_methods_config',
      toJson: _paymentMethodsConfigToJson,
    )
    required List<PaymentMethodConfigModel> paymentMethodsConfig,
  }) = _PaymentMethodsConfigModel;

  factory PaymentMethodsConfigModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodsConfigModelFromJson(json);

  @override
  Map<String, dynamic> toJson();

  factory PaymentMethodsConfigModel.fromEntity(PaymentMethodsConfig entity) {
    return PaymentMethodsConfigModel(
      paymentMethodsConfig: entity.paymentMethodsConfig
          .map((e) => PaymentMethodConfigModel.fromEntity(e))
          .toList(),
    );
  }

  PaymentMethodsConfig toEntity() {
    return PaymentMethodsConfig(
      paymentMethodsConfig: paymentMethodsConfig
          .map((e) => e.toEntity())
          .toList(),
    );
  }
}

List<Map<String, dynamic>>? _paymentMethodsConfigToJson(
  List<PaymentMethodConfigModel>? paymentMethodsConfig,
) => paymentMethodsConfig?.map((e) => e.toJson()).toList();

@freezed
abstract class PaymentMethodConfigModel with _$PaymentMethodConfigModel {
  const PaymentMethodConfigModel._();

  const factory PaymentMethodConfigModel({
    @JsonKey(name: 'payment_method_id') required int paymentMethodId,
    @JsonKey(name: 'branches_selected') required List<int> branchesSelected,
    @JsonKey(name: 'min_branch_priority', includeToJson: false)
    int? minBranchPriority,
    @JsonKey(name: 'discount') double? discount,
    @JsonKey(name: 'qr_type', fromJson: qrTypeFromJson, toJson: qrTypeToJson)
    QrType? qrType,

    /// Interno: 1=lun…7=dom. En JSON: `Mon`…`Sun`. Vacío = nunca.
    @JsonKey(
      name: 'discount_enabled_weekdays',
      includeIfNull: false,
      fromJson: weekdaysFromApi,
      toJson: weekdaysToApi,
    )
    List<int>? discountEnabledWeekdays,
    @JsonKey(
      name: 'discount_mode',
      includeIfNull: false,
      readValue: _readDiscountMode,
      fromJson: discountModeFromApi,
      toJson: discountModeToApi,
    )
    PaymentAdjustmentDisplayMode? discountMode,
    @JsonKey(
      name: 'card_types',
      includeIfNull: false,
      toJson: _cardTypesToPutJson,
    )
    List<PaymentCardTypeAdminModel>? cardTypes,
    @JsonKey(
      name: 'is_enabled',
      includeIfNull: false,
      readValue: _readIsEnabled,
      fromJson: isEnabledFromApi,
      toJson: isEnabledToApi,
    )
    bool? isEnabled,
  }) = _PaymentMethodConfigModel;

  factory PaymentMethodConfigModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodConfigModelFromJson(json);

  factory PaymentMethodConfigModel.fromEntity(PaymentMethodConfig entity) {
    return PaymentMethodConfigModel(
      paymentMethodId: entity.paymentMethodId,
      branchesSelected: entity.branchesSelected,
      minBranchPriority: entity.minBranchPriority,
      discount: entity.discount,
      qrType: entity.qrType,
      discountEnabledWeekdays: entity.discountEnabledWeekdays,
      discountMode: entity.discountMode,
      cardTypes: entity.cardTypes
          .map(PaymentCardTypeAdminModel.fromEntity)
          .toList(),
      isEnabled: entity.isEnabled,
    );
  }

  PaymentMethodConfig toEntity() {
    return PaymentMethodConfig(
      paymentMethodId: paymentMethodId,
      branchesSelected: branchesSelected,
      minBranchPriority: minBranchPriority,
      discount: discount,
      qrType: qrType,
      discountEnabledWeekdays: discountEnabledWeekdays,
      discountMode: discountMode,
      cardTypes:
          cardTypes
              ?.map((e) => e.toEntity(paymentMethodId: paymentMethodId))
              .toList() ??
          const [],
      isEnabled: isEnabled,
    );
  }
}

List<Map<String, dynamic>>? _cardTypesToPutJson(
  List<PaymentCardTypeAdminModel>? cardTypes,
) => cardTypes?.map((e) => e.toPutJson()).toList();

Object? _readDiscountMode(Map<dynamic, dynamic> json, String key) =>
    json['discount_mode'] ?? json['discountMode'];

Object? _readIsEnabled(Map<dynamic, dynamic> json, String key) =>
    json['is_enabled'] ?? json['isEnabled'];

bool? isEnabledToApi(bool? value) => value;
