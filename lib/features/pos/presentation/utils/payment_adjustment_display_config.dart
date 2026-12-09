/// How payment-method discount/surcharge is rendered on the printed ticket.
///
/// Temporary local source — will later come from backend / PDV config.
///
/// Nota: el **recargo** nunca se imprime como línea; siempre se absorbe
/// inflando precios de ítem. Solo el descuento usa [itemLevel] / [footer].
enum PaymentAdjustmentDisplayMode {
  /// Per-item discount lines when the net adjustment is a discount.
  itemLevel,

  /// Keep item prices untouched for discounts; show a single discount line.
  footer,
}

/// Fuente temporal; luego vendrá de back/PDV.
const kPaymentAdjustmentDisplayMode = PaymentAdjustmentDisplayMode.itemLevel;
