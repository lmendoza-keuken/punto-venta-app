/// Cuota de admin. `id` llega en GET v2; en el PUT se omite.
class PaymentInstallmentAdmin {
  final int? id;
  final int quantity;
  final double? discount;

  /// Días [DateTime.weekday] (1=lun…7=dom) en que aplica el % de esta cuota.
  /// `null` = no enviado / default todos. Lista vacía = nunca.
  final List<int>? discountEnabledWeekdays;

  const PaymentInstallmentAdmin({
    this.id,
    required this.quantity,
    this.discount,
    this.discountEnabledWeekdays,
  });

  PaymentInstallmentAdmin copyWith({
    int? id,
    int? quantity,
    double? discount,
    List<int>? discountEnabledWeekdays,
  }) {
    return PaymentInstallmentAdmin(
      id: id ?? this.id,
      quantity: quantity ?? this.quantity,
      discount: discount ?? this.discount,
      discountEnabledWeekdays:
          discountEnabledWeekdays ?? this.discountEnabledWeekdays,
    );
  }
}

/// Tipo de tarjeta de admin. `id` llega en GET v2; en el PUT se omite.
class PaymentCardTypeAdmin {
  final int? id;
  final int paymentMethodId;
  final String type;
  final String? description;
  final List<PaymentInstallmentAdmin> installments;

  const PaymentCardTypeAdmin({
    this.id,
    required this.paymentMethodId,
    required this.type,
    this.description,
    this.installments = const [],
  });

  String get label => (description != null && description!.trim().isNotEmpty)
      ? description!
      : type;

  PaymentCardTypeAdmin copyWith({
    int? id,
    int? paymentMethodId,
    String? type,
    String? description,
    List<PaymentInstallmentAdmin>? installments,
  }) {
    return PaymentCardTypeAdmin(
      id: id ?? this.id,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId,
      type: type ?? this.type,
      description: description ?? this.description,
      installments: installments ?? this.installments,
    );
  }
}
