import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

class PaymentMethodDetails {
  final String? accountOwner;
  final String? bankId;
  final String? checkNumber;
  final String? transferId;
  final String? verificationId;
  final String? orderId;

  const PaymentMethodDetails({
    this.accountOwner,
    this.bankId,
    this.checkNumber,
    this.transferId,
    this.verificationId,
    this.orderId,
  });

  PaymentMethodDetails copyWith({
    String? accountOwner,
    String? bankId,
    String? checkNumber,
    String? transferId,
    String? verificationId,
    String? orderId,
  }) {
    return PaymentMethodDetails(
      accountOwner: accountOwner ?? this.accountOwner,
      bankId: bankId ?? this.bankId,
      checkNumber: checkNumber ?? this.checkNumber,
      transferId: transferId ?? this.transferId,
      verificationId: verificationId ?? this.verificationId,
      orderId: orderId ?? this.orderId,
    );
  }

  factory PaymentMethodDetails.fromJson(Map<String, dynamic> json) {
    final orderId = json['order_id'] ??
        json['orderId'] ??
        json['qr_id'] ??
        json['qrId'];
    return PaymentMethodDetails(
      accountOwner: json['account_owner'] as String?,
      bankId: json['bank_id'] as String?,
      checkNumber: json['check_number'] as String?,
      transferId: json['transfer_id'] as String?,
      verificationId: json['verification_id'] as String?,
      orderId: orderId?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (accountOwner != null) 'account_owner': accountOwner,
        if (bankId != null) 'bank_id': bankId,
        if (checkNumber != null) 'check_number': checkNumber,
        if (transferId != null) 'transfer_id': transferId,
        if (verificationId != null) 'verification_id': verificationId,
        if (orderId != null) 'order_id': orderId,
      };
}

class PaymentMethod {
  final int id;
  final String description;
  final String shortDescription;
  final String deleteAt;
  final double? amount;
  final double? receivedAmount;
  final PaymentMethodDetails? details;
  final QrType? qrType;

  /// Percentual signed adjustment from backend.
  /// `> 0` discount %, `< 0` surcharge %.
  final double? discount;

  /// Cómo imprimir desc./recargo de este medio (preferencia local).
  final PaymentAdjustmentDisplayMode? adjustmentDisplayMode;

  /// Días [DateTime.weekday] en que aplica el % (null = todos).
  final List<int>? discountEnabledWeekdays;

  const PaymentMethod({
    required this.id,
    required this.description,
    required this.shortDescription,
    required this.deleteAt,
    this.amount,
    this.receivedAmount,
    this.details,
    this.qrType,
    this.discount,
    this.adjustmentDisplayMode,
    this.discountEnabledWeekdays,
  });

  /// % a usar en cobro/UI hoy (0 si el día no está habilitado).
  double? effectiveDiscount([DateTime? at]) {
    final raw = discount;
    if (raw == null || raw == 0) return raw;
    final days = discountEnabledWeekdays ?? kAllWeekdays;
    if (days.isEmpty) return 0;
    final day = (at ?? DateTime.now()).weekday;
    if (!days.contains(day)) return 0;
    return raw;
  }

  bool get isAdjustmentEnabledToday {
    final days = discountEnabledWeekdays ?? kAllWeekdays;
    if (days.isEmpty) return false;
    return days.contains(DateTime.now().weekday);
  }

  PaymentMethod copyWith({
    int? id,
    String? description,
    String? shortDescription,
    String? deleteAt,
    double? amount,
    double? receivedAmount,
    bool clearReceivedAmount = false,
    PaymentMethodDetails? details,
    QrType? qrType,
    double? discount,
    PaymentAdjustmentDisplayMode? adjustmentDisplayMode,
    List<int>? discountEnabledWeekdays,
  }) {
    return PaymentMethod(
      id: id ?? this.id,
      description: description ?? this.description,
      shortDescription: shortDescription ?? this.shortDescription,
      deleteAt: deleteAt ?? this.deleteAt,
      amount: amount ?? this.amount,
      receivedAmount:
          clearReceivedAmount ? null : (receivedAmount ?? this.receivedAmount),
      details: details ?? this.details,
      qrType: qrType ?? this.qrType,
      discount: discount ?? this.discount,
      adjustmentDisplayMode:
          adjustmentDisplayMode ?? this.adjustmentDisplayMode,
      discountEnabledWeekdays:
          discountEnabledWeekdays ?? this.discountEnabledWeekdays,
    );
  }
}
