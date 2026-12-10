/// How payment-method discount/surcharge is rendered on the printed ticket.
///
/// Fuente: [PdvConfig.paymentAdjustmentDisplayMode] (opciones PDV).
/// Descuento y recargo usan el **mismo** modo.
enum PaymentAdjustmentDisplayMode {
  /// Línea de desc./recargo prorrateada bajo cada ítem + resumen al pie.
  itemLevel,

  /// Precios de ítem sin tocar; una sola línea de desc./recargo al pie.
  footer,
}

extension PaymentAdjustmentDisplayModeX on PaymentAdjustmentDisplayMode {
  String get storageValue => name;

  String get label {
    switch (this) {
      case PaymentAdjustmentDisplayMode.itemLevel:
        return 'Por ítem (línea)';
      case PaymentAdjustmentDisplayMode.footer:
        return 'Al pie del ticket';
    }
  }

  static PaymentAdjustmentDisplayMode fromStorage(
    String? value, {
    PaymentAdjustmentDisplayMode fallback =
        PaymentAdjustmentDisplayMode.itemLevel,
  }) {
    if (value == null || value.isEmpty) return fallback;
    for (final mode in PaymentAdjustmentDisplayMode.values) {
      if (mode.name == value) return mode;
    }
    return fallback;
  }
}

/// Default si el PDV aún no tiene preferencia guardada.
const kDefaultPaymentAdjustmentDisplayMode =
    PaymentAdjustmentDisplayMode.itemLevel;
