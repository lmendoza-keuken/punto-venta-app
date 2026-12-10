import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';

// =============================================================================
// TEMP MOCK — % descuento/recargo por medio (ids de catálogo).
// Solo para QA local; dejar [kPaymentMethodDiscountMockEnabled] en false en prod.
// =============================================================================

const bool kPaymentMethodDiscountMockEnabled = true;

/// id → discount (% con signo: `>0` descuento, `<0` recargo).
const Map<int, double> kPaymentMethodDiscountMockById = {
  1: 10, // Efectivo
  2: -15.00, // Tarjeta crédito
  3: 0.0, // Tarjeta débito
};

List<PaymentMethod> applyPaymentMethodDiscountMock(
  List<PaymentMethod> methods,
) {
  if (!kPaymentMethodDiscountMockEnabled) return methods;
  return methods
      .map((pm) {
        final mocked = kPaymentMethodDiscountMockById[pm.id];
        if (mocked == null) return pm;
        return pm.copyWith(discount: mocked);
      })
      .toList(growable: false);
}

PaymentMethod applyPaymentMethodDiscountMockOne(PaymentMethod method) {
  if (!kPaymentMethodDiscountMockEnabled) return method;
  final mocked = kPaymentMethodDiscountMockById[method.id];
  if (mocked == null) return method;
  return method.copyWith(discount: mocked);
}
