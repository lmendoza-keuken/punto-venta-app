import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

part 'payment_method_model.freezed.dart';
part 'payment_method_model.g.dart';

@freezed
abstract class PaymentInstallmentModel with _$PaymentInstallmentModel {
  const PaymentInstallmentModel._();

  const factory PaymentInstallmentModel({
    /// Cantidad de cuotas (1, 3, 6, 12, …).
    @JsonKey(name: 'quantity') required int quantity,

    /// % con signo de esa cuota (`>0` descuento, `<0` recargo).
    @JsonKey(name: 'discount') double? discount,

    /// Días de esa cuota si el catálogo los envía. Interno 1=lun…7=dom.
    @JsonKey(
      name: 'discount_enabled_weekdays',
      includeIfNull: false,
      fromJson: weekdaysFromApi,
      toJson: weekdaysToApi,
    )
    List<int>? discountEnabledWeekdays,
  }) = _PaymentInstallmentModel;

  factory PaymentInstallmentModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentInstallmentModelFromJson(json);

  factory PaymentInstallmentModel.fromEntity(PaymentInstallment entity) {
    return PaymentInstallmentModel(
      quantity: entity.quantity,
      discount: entity.discount,
      discountEnabledWeekdays: entity.discountEnabledWeekdays,
    );
  }

  PaymentInstallment toEntity() {
    return PaymentInstallment(
      quantity: quantity,
      discount: discount,
      discountEnabledWeekdays: discountEnabledWeekdays,
    );
  }
}

@freezed
abstract class PaymentCardTypeModel with _$PaymentCardTypeModel {
  const PaymentCardTypeModel._();

  const factory PaymentCardTypeModel({
    /// Identificador de marca: `visa`, `mastercard`, `amex`, `naranja`, …
    @JsonKey(name: 'type') required String type,
    @JsonKey(name: 'description') String? description,
    @JsonKey(name: 'installments') List<PaymentInstallmentModel>? installments,
  }) = _PaymentCardTypeModel;

  factory PaymentCardTypeModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentCardTypeModelFromJson(json);

  factory PaymentCardTypeModel.fromEntity(PaymentCardType entity) {
    return PaymentCardTypeModel(
      type: entity.type,
      description: entity.description,
      installments: entity.installments
          .map(PaymentInstallmentModel.fromEntity)
          .toList(),
    );
  }

  PaymentCardType toEntity() {
    return PaymentCardType(
      type: type,
      description: description,
      installments: installments?.map((e) => e.toEntity()).toList() ?? const [],
    );
  }
}

@freezed
abstract class PaymentMethodModel with _$PaymentMethodModel {
  const PaymentMethodModel._();

  const factory PaymentMethodModel({
    @JsonKey(name: 'id') int? id,
    @JsonKey(name: 'description') String? description,
    @JsonKey(name: 'short_description') String? shortDescription,
    @JsonKey(name: 'deleted_at') String? deletedAt,
    @JsonKey(name: 'qr_type', fromJson: qrTypeFromJson, toJson: qrTypeToJson)
    QrType? qrType,

    /// % del medio (`>0` descuento, `<0` recargo). En tarjetas puede
    /// complementar / ser default si no hay cuota elegida.
    @JsonKey(name: 'discount') double? discount,

    /// Días del método. Interno 1=lun…7=dom. Con cuotas el backend manda `[]`.
    @JsonKey(
      name: 'discount_enabled_weekdays',
      includeIfNull: false,
      fromJson: weekdaysFromApi,
      toJson: weekdaysToApi,
    )
    List<int>? discountEnabledWeekdays,

    /// Cómo mostrar desc./recargo en el ticket (`footer` \| `itemInline` \| `itemLevel`).
    @JsonKey(
      name: 'discount_mode',
      includeIfNull: false,
      readValue: _readDiscountMode,
      fromJson: discountModeFromApi,
      toJson: discountModeToApi,
    )
    PaymentAdjustmentDisplayMode? discountMode,

    /// Solo débito/crédito: marcas + cuotas con % propio.
    @JsonKey(name: 'card_types') List<PaymentCardTypeModel>? cardTypes,

    /// `S` tarjeta, `N` no. Settings muestra admin de marcas/cuotas si es S.
    @JsonKey(
      name: 'is_card',
      includeIfNull: false,
      readValue: _readIsCard,
      fromJson: isCardFromApi,
      toJson: isCardToApi,
    )
    bool? isCard,

    /// Habilitado para cobro. `false` lo oculta en confirmación.
    @JsonKey(
      name: 'is_enabled',
      includeIfNull: false,
      readValue: _readIsEnabled,
      fromJson: isEnabledFromApi,
      toJson: isEnabledToApi,
    )
    bool? isEnabled,
  }) = _PaymentMethodModel;

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodModelFromJson(json);

  factory PaymentMethodModel.fromEntity(PaymentMethod pm) {
    return PaymentMethodModel(
      id: pm.id,
      description: pm.description,
      shortDescription: pm.shortDescription,
      deletedAt: pm.deleteAt,
      qrType: pm.qrType,
      discount: pm.discount,
      discountEnabledWeekdays: pm.discountEnabledWeekdays,
      discountMode: pm.adjustmentDisplayMode,
      cardTypes: pm.cardTypes?.map(PaymentCardTypeModel.fromEntity).toList(),
      isCard: pm.isCard,
      isEnabled: pm.isEnabled,
    );
  }

  PaymentMethod toEntity({bool inferQrTypeIfMissing = true}) {
    return PaymentMethod(
      id: id ?? 0,
      description: description ?? "",
      shortDescription: shortDescription ?? "",
      deleteAt: deletedAt ?? "",
      qrType:
          qrType ??
          (inferQrTypeIfMissing
              ? _inferQrType(description, shortDescription)
              : null),
      discount: discount,
      discountEnabledWeekdays: discountEnabledWeekdays,
      adjustmentDisplayMode: discountMode,
      cardTypes: cardTypes?.map((e) => e.toEntity()).toList(),
      isCard: isCard,
      isEnabled: isEnabled ?? true,
    );
  }
}

Object? _readDiscountMode(Map<dynamic, dynamic> json, String key) =>
    json['discount_mode'] ?? json['discountMode'];

Object? _readIsCard(Map<dynamic, dynamic> json, String key) =>
    json['is_card'] ?? json['isCard'];

/// GET catálogo → bool. `S`/`N` (también bool/1/0). `null` si no vino.
bool? isCardFromApi(dynamic raw) {
  if (raw == null) return null;
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  final value = raw.toString().trim().toUpperCase();
  if (value.isEmpty) return null;
  if (value == 'S' || value == 'Y' || value == 'TRUE' || value == '1') {
    return true;
  }
  if (value == 'N' || value == 'FALSE' || value == '0') {
    return false;
  }
  return null;
}

String? isCardToApi(bool? value) {
  if (value == null) return null;
  return value ? 'S' : 'N';
}

Object? _readIsEnabled(Map<dynamic, dynamic> json, String key) =>
    json['is_enabled'] ?? json['isEnabled'];

bool? isEnabledToApi(bool? value) => value;

/// Mientras el backend no envíe `qr_type`, se infiere por descripción.
QrType? _inferQrType(String? description, String? shortDescription) {
  final text = '${description ?? ''} ${shortDescription ?? ''}'.toLowerCase();
  if (text.contains('pvs')) return QrType.pvs;
  if (text.contains('mercadopago') || text.contains('mercado pago')) {
    return QrType.mp;
  }
  return null;
}
