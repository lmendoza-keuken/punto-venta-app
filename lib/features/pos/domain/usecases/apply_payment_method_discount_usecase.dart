import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';

class PaymentMethodAdjustment {
  final PaymentMethod payment;
  final double baseAmount;
  final double adjustedAmount;

  const PaymentMethodAdjustment({
    required this.payment,
    required this.baseAmount,
    required this.adjustedAmount,
  });
}

class PaymentAdjustmentResult {
  final List<PaymentMethodAdjustment> payments;
  final double baseTotal;
  final double adjustedTotal;
  final double netAdjustment;

  const PaymentAdjustmentResult({
    required this.payments,
    required this.baseTotal,
    required this.adjustedTotal,
    required this.netAdjustment,
  });

  /// Factor to scale ticket item prices when net is a surcharge.
  double get netFactor =>
      baseTotal == 0 ? 1.0 : adjustedTotal / baseTotal;

  bool get hasSurcharge => netAdjustment > 0;
  bool get hasDiscount => netAdjustment < 0;
  bool get hasAdjustment => netAdjustment != 0;
}

/// Applies signed `discount` % per payment method.
///
/// `discount > 0` → discount; `discount < 0` → surcharge.
/// Cashier-allocated [PaymentMethod.amount] is treated as the **base** portion.
class ApplyPaymentMethodDiscountUseCase {
  const ApplyPaymentMethodDiscountUseCase();

  static double round2(double value) =>
      double.parse(value.toStringAsFixed(2));

  /// `adjusted = round2(base * (1 - discount / 100))`
  static double applyToAmount(double base, double? discount) {
    if (discount == null || discount == 0) {
      return round2(base);
    }
    return round2(base * (1 - discount / 100));
  }

  /// Inversa: el cajero ingresa lo cobrado y se obtiene la porción de venta.
  /// `base = round2(adjusted / (1 - discount / 100))`
  static double baseFromAdjusted(double adjusted, double? discount) {
    final collected = round2(adjusted);
    if (discount == null || discount == 0) {
      return collected;
    }
    final factor = 1 - discount / 100;
    if (factor == 0) return collected;
    return round2(collected / factor);
  }

  /// Factor para reescalar ítems/impuestos con el neto de medios de pago.
  /// Recargo → > 1; descuento → < 1; sin ajuste → 1.
  /// Así IVA/IIBB/etc. coinciden con el Total a cobrar.
  static double surchargeTaxFactor({
    required double baseTotal,
    required double adjustedTotal,
    required double netAdjustment,
  }) {
    if (netAdjustment == 0 || baseTotal == 0) return 1.0;
    return adjustedTotal / baseTotal;
  }

  /// % neto de medios sobre la venta (misma tasa que el prorrateo del ticket).
  ///
  /// Convención igual a [PaymentMethod.discount]: `>0` descuento, `<0` recargo.
  /// En ticket itemLevel: `lineAdj = |neto| × (línea / base)` ≡ `línea × |%| / 100`.
  static double netDiscountPercent({
    required double baseTotal,
    required double netAdjustment,
  }) {
    if (netAdjustment == 0 || baseTotal == 0) return 0.0;
    return round2(-netAdjustment / baseTotal * 100);
  }

  /// Monto de desc./recargo de una línea (impresión itemLevel).
  static double lineAdjustmentAmount({
    required double lineBase,
    required double baseTotal,
    required double netAdjustment,
  }) {
    if (netAdjustment == 0 || baseTotal == 0 || lineBase <= 0) return 0.0;
    return round2(netAdjustment.abs() * (lineBase / baseTotal));
  }

  /// Delta de un medio cuando [PaymentMethod.amount] ya es el cobrado (ajustado).
  /// Positivo = recargo; negativo = descuento; `0` si no aplica.
  ///
  /// Usa [PaymentMethod.discount] crudo (histórico del ticket), no el efectivo
  /// por día — la reimpresión debe reflejar lo cobrado.
  static double paymentAdjustmentDelta(PaymentMethod payment) {
    final discount = payment.discount ?? 0.0;
    final amount = payment.amount;
    if (discount == 0 || amount == null) return 0.0;
    final base = baseFromAdjusted(amount, discount);
    return round2(amount - base);
  }

  static double scaleTaxAmount(double amount, double factor) {
    if (factor == 1.0) return round2(amount);
    return round2(amount * factor);
  }

  static Map<String, double>? scaleTaxBreakdown(
    Map<String, double>? byRate,
    double factor,
  ) {
    if (byRate == null || factor == 1.0) return byRate;
    return byRate.map(
      (key, value) => MapEntry(key, scaleTaxAmount(value, factor)),
    );
  }

  PaymentAdjustmentResult call({
    required double baseTotal,
    required List<PaymentMethod> payments,
  }) {
    final adjustments = <PaymentMethodAdjustment>[];
    var adjustedSum = 0.0;

    for (final pm in payments) {
      final baseAmount = pm.amount ?? 0.0;
      final adjustedAmount = applyToAmount(baseAmount, pm.effectiveDiscount());
      adjustments.add(
        PaymentMethodAdjustment(
          payment: pm,
          baseAmount: round2(baseAmount),
          adjustedAmount: adjustedAmount,
        ),
      );
      adjustedSum += adjustedAmount;
    }

    final adjustedTotal = round2(adjustedSum);
    final normalizedBase = round2(baseTotal);
    return PaymentAdjustmentResult(
      payments: adjustments,
      baseTotal: normalizedBase,
      adjustedTotal: adjustedTotal,
      netAdjustment: round2(adjustedTotal - normalizedBase),
    );
  }

  /// Returns payment methods with [PaymentMethod.amount] set to the
  /// **adjusted** (collected) amount for invoice / ProcessSale payload.
  ///
  /// También fija [PaymentMethod.discount] al % **efectivo de hoy** (0 si el
  /// día no está habilitado) para que ticket/payload reflejen lo cobrado.
  List<PaymentMethod> toAdjustedPaymentMethods(
    PaymentAdjustmentResult result,
  ) {
    return result.payments
        .map(
          (a) => a.payment.copyWith(
            amount: a.adjustedAmount,
            discount: a.payment.effectiveDiscount() ?? 0,
          ),
        )
        .toList();
  }
}
