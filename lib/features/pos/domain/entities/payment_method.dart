import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

/// Cuota de un [PaymentCardType] con su % propio.
class PaymentInstallment {
  /// Cantidad de cuotas (1, 3, 6, 12, …).
  final int quantity;

  /// % con signo (`>0` descuento, `<0` recargo).
  final double? discount;

  /// Días [DateTime.weekday] en que aplica el % de esta cuota.
  /// `null` = default todos. Lista vacía = nunca.
  final List<int>? discountEnabledWeekdays;

  const PaymentInstallment({
    required this.quantity,
    this.discount,
    this.discountEnabledWeekdays,
  });

  PaymentInstallment copyWith({
    int? quantity,
    double? discount,
    List<int>? discountEnabledWeekdays,
  }) {
    return PaymentInstallment(
      quantity: quantity ?? this.quantity,
      discount: discount ?? this.discount,
      discountEnabledWeekdays:
          discountEnabledWeekdays ?? this.discountEnabledWeekdays,
    );
  }
}

/// Marca de tarjeta (Visa, Mastercard, …) con sus cuotas.
class PaymentCardType {
  /// Identificador: `visa`, `mastercard`, `amex`, `naranja`, …
  final String type;
  final String? description;
  final List<PaymentInstallment> installments;

  const PaymentCardType({
    required this.type,
    this.description,
    this.installments = const [],
  });

  String get label => (description != null && description!.trim().isNotEmpty)
      ? description!
      : type;
}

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
    final orderId =
        json['order_id'] ?? json['orderId'] ?? json['qr_id'] ?? json['qrId'];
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

  /// Percentual signed adjustment from backend (nivel medio).
  /// `> 0` discount %, `< 0` surcharge %.
  /// En tarjetas, si hay [selectedInstallment], el % efectivo es el de la cuota.
  final double? discount;

  /// Marcas + cuotas (débito/crédito). Null en medios sin tarjeta.
  final List<PaymentCardType>? cardTypes;

  /// Marca elegida al cobrar (solo si [cardTypes] no está vacío).
  final PaymentCardType? selectedCardType;

  /// Cuota elegida al cobrar (define el % vía [effectiveDiscount]).
  final PaymentInstallment? selectedInstallment;

  /// Cómo imprimir desc./recargo de este medio (`discount_mode` del catálogo).
  final PaymentAdjustmentDisplayMode? adjustmentDisplayMode;

  /// Días [DateTime.weekday] en que aplica el % (null = todos).
  final List<int>? discountEnabledWeekdays;

  /// `is_card` del catálogo: `true` = S, `false` = N. `null` = GET viejo.
  final bool? isCard;

  /// `is_enabled` del catálogo / config. Default `true` si el GET no lo trae.
  final bool isEnabled;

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
    this.cardTypes,
    this.selectedCardType,
    this.selectedInstallment,
    this.adjustmentDisplayMode,
    this.discountEnabledWeekdays,
    this.isCard,
    this.isEnabled = true,
  });

  bool get hasCardTypes => cardTypes != null && cardTypes!.isNotEmpty;

  /// `deleted_at` con valor: dado de baja. Pesa más que [isEnabled].
  bool get isDeleted => deleteAt.trim().isNotEmpty;

  /// Confirmación: no listar bajas ni deshabilitados.
  bool get isAvailableForCheckout => !isDeleted && isEnabled;

  /// Settings: tarjetas/cuotas si `is_card` es S. Sin el campo, se muestra.
  bool get showsCardTypesAdmin => isCard ?? true;

  /// Subtítulo UI: "Visa · 3 cuotas" o shortDescription.
  String get selectionLabel {
    return cardSelectionLabel ?? shortDescription;
  }

  /// Marca y cuotas usadas en el cobro. Null si el medio no eligió tarjeta.
  String? get cardSelectionLabel {
    final card = selectedCardType;
    if (card == null) return null;
    final installment = selectedInstallment;
    if (installment == null) return card.label;
    final cuotas = installment.quantity;
    final cuotasLabel = cuotas == 1 ? '1 cuota' : '$cuotas cuotas';
    return '${card.label} · $cuotasLabel';
  }

  /// `true` si alguna marca tiene cuotas: los días viven en cada cuota.
  bool get usesInstallmentWeekdays {
    final cards = cardTypes;
    if (cards == null) return false;
    return cards.any((card) => card.installments.isNotEmpty);
  }

  /// Días que gobiernan el % de hoy.
  /// Con cuota elegida: días de esa cuota. Si no: días del medio.
  List<int> adjustmentWeekdays() {
    if (selectedInstallment != null) {
      return selectedInstallment!.discountEnabledWeekdays ?? kAllWeekdays;
    }
    return discountEnabledWeekdays ?? kAllWeekdays;
  }

  /// % a usar en cobro/UI hoy (0 si el día no está habilitado).
  /// Prioridad: cuota seleccionada → discount del medio.
  /// Días: cuota si hay selección; si no, días del medio.
  double? effectiveDiscount([DateTime? at]) {
    final raw = selectedInstallment?.discount ?? discount;
    if (raw == null || raw == 0) return raw;
    final days = adjustmentWeekdays();
    if (days.isEmpty) return 0;
    final day = (at ?? DateTime.now()).weekday;
    if (!days.contains(day)) return 0;
    return raw;
  }

  bool get isAdjustmentEnabledToday {
    final days = adjustmentWeekdays();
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
    bool clearQrType = false,
    double? discount,
    List<PaymentCardType>? cardTypes,
    PaymentCardType? selectedCardType,
    PaymentInstallment? selectedInstallment,
    bool clearCardSelection = false,
    PaymentAdjustmentDisplayMode? adjustmentDisplayMode,
    List<int>? discountEnabledWeekdays,
    bool? isCard,
    bool? isEnabled,
  }) {
    return PaymentMethod(
      id: id ?? this.id,
      description: description ?? this.description,
      shortDescription: shortDescription ?? this.shortDescription,
      deleteAt: deleteAt ?? this.deleteAt,
      amount: amount ?? this.amount,
      receivedAmount: clearReceivedAmount
          ? null
          : (receivedAmount ?? this.receivedAmount),
      details: details ?? this.details,
      qrType: clearQrType ? null : (qrType ?? this.qrType),
      discount: discount ?? this.discount,
      cardTypes: cardTypes ?? this.cardTypes,
      selectedCardType: clearCardSelection
          ? null
          : (selectedCardType ?? this.selectedCardType),
      selectedInstallment: clearCardSelection
          ? null
          : (selectedInstallment ?? this.selectedInstallment),
      adjustmentDisplayMode:
          adjustmentDisplayMode ?? this.adjustmentDisplayMode,
      discountEnabledWeekdays:
          discountEnabledWeekdays ?? this.discountEnabledWeekdays,
      isCard: isCard ?? this.isCard,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}

/// GET → bool. Acepta bool, 1/0 y `true`/`false`. `null` si no vino.
bool? isEnabledFromApi(dynamic raw) {
  if (raw == null) return null;
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  final value = raw.toString().trim().toLowerCase();
  if (value.isEmpty) return null;
  if (value == 'true' || value == '1' || value == 's') return true;
  if (value == 'false' || value == '0' || value == 'n') return false;
  return null;
}

/// Reconstruye marca/cuotas del ticket o payload para imprimir/reimprimir.
PaymentMethod restorePaymentMethodCardSelection(
  PaymentMethod method, {
  String? cardType,
  int? installments,
}) {
  final type = cardType?.trim();
  if (type == null || type.isEmpty) return method;

  PaymentCardType? matched;
  for (final card in method.cardTypes ?? const <PaymentCardType>[]) {
    if (card.type.toLowerCase() == type.toLowerCase()) {
      matched = card;
      break;
    }
  }
  final selectedCard =
      matched ?? PaymentCardType(type: type, description: type);

  PaymentInstallment? selectedInstallment;
  if (installments != null) {
    for (final installment in selectedCard.installments) {
      if (installment.quantity == installments) {
        selectedInstallment = installment;
        break;
      }
    }
    selectedInstallment ??= PaymentInstallment(quantity: installments);
  }

  return method.copyWith(
    selectedCardType: selectedCard,
    selectedInstallment: selectedInstallment,
  );
}
