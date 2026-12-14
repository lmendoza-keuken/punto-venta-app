import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

class PaymentMethodConfig {
  final int paymentMethodId;
  final List<int> branchesSelected;
  final int? minBranchPriority;

  /// % del medio con signo: positivo descuento, negativo recargo.
  final double? discount;

  /// QR del medio. `null` = sin QR.
  final QrType? qrType;

  /// Días [DateTime.weekday] (1=lun…7=dom) en que aplica el %.
  /// `null` = no enviado / usar default (todos). Lista vacía = nunca.
  final List<int>? discountEnabledWeekdays;

  /// Tarjetas y cuotas del método (config v2).
  final List<PaymentCardTypeAdmin> cardTypes;

  /// Cómo mostrar desc./recargo en el ticket (`footer` \| `itemInline` \| `itemLevel`).
  final PaymentAdjustmentDisplayMode? discountMode;

  /// Habilitado en caja. `null` = GET viejo / no enviado.
  final bool? isEnabled;

  const PaymentMethodConfig({
    required this.paymentMethodId,
    required this.branchesSelected,
    this.minBranchPriority,
    this.discount,
    this.qrType,
    this.discountEnabledWeekdays,
    this.cardTypes = const [],
    this.discountMode,
    this.isEnabled,
  });

  factory PaymentMethodConfig.fromJson(Map<String, dynamic> json) {
    final daysRaw =
        json['discountEnabledWeekdays'] ?? json['discount_enabled_weekdays'];
    final discountRaw = json['discount'];
    return PaymentMethodConfig(
      paymentMethodId:
          (json['paymentMethodId'] ?? json['payment_method_id']) as int,
      branchesSelected: List<int>.from(
        (json['branchesSelected'] ?? json['branches_selected']) as List,
      ),
      minBranchPriority:
          (json['minBranchPriority'] ?? json['min_branch_priority']) as int?,
      discount: discountRaw is num ? discountRaw.toDouble() : null,
      qrType: qrTypeFromJson(json['qrType'] ?? json['qr_type']),
      discountEnabledWeekdays: daysRaw is List
          ? weekdaysFromApi(daysRaw)
          : null,
      discountMode: discountModeFromApi(
        json['discountMode'] ?? json['discount_mode'],
      ),
      isEnabled: isEnabledFromApi(json['isEnabled'] ?? json['is_enabled']),
    );
  }

  Map<String, dynamic> toJson() => {
    'paymentMethodId': paymentMethodId,
    'branchesSelected': branchesSelected,
    'minBranchPriority': minBranchPriority,
    if (discount != null) 'discount': discount,
    'qr_type': qrTypeToJson(qrType),
    if (discountEnabledWeekdays != null)
      'discount_enabled_weekdays': weekdaysToApi(discountEnabledWeekdays),
    if (discountMode != null) 'discount_mode': discountMode!.storageValue,
    if (isEnabled != null) 'is_enabled': isEnabled,
  };
}

class PaymentMethodsConfig {
  final List<PaymentMethodConfig> paymentMethodsConfig;

  const PaymentMethodsConfig({required this.paymentMethodsConfig});
}
