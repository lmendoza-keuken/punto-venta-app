import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';

// =============================================================================
// TEMP MOCK — % + card_types/cuotas (ids de catálogo).
// Solo para QA local mientras el GET payment_methods/ no traiga estos campos.
// Dejar [kPaymentMethodDiscountMockEnabled] en false en prod.
// =============================================================================

const bool kPaymentMethodDiscountMockEnabled = false;

/// id → discount del medio (% con signo).
const Map<int, double> kPaymentMethodDiscountMockById = {
  1: 10.0, // Efectivo
  2: 0.0, // Débito
  3: -5.0, // Crédito
  4: 5.0, // Transferencia
};

/// id → card_types (solo débito/crédito). Shape = response example.
final Map<int, List<PaymentCardType>> kPaymentMethodCardTypesMockById = {
  2: const [
    PaymentCardType(
      type: 'visa',
      description: 'Visa',
      installments: [PaymentInstallment(quantity: 1, discount: 0.0)],
    ),
    PaymentCardType(
      type: 'mastercard',
      description: 'Mastercard',
      installments: [PaymentInstallment(quantity: 1, discount: 0.0)],
    ),
    PaymentCardType(
      type: 'cabal',
      description: 'Cabal',
      installments: [PaymentInstallment(quantity: 1, discount: 0.0)],
    ),
  ],
  3: const [
    PaymentCardType(
      type: 'visa',
      description: 'Visa',
      installments: [
        PaymentInstallment(quantity: 1, discount: 0.0),
        PaymentInstallment(quantity: 3, discount: -5.0),
        PaymentInstallment(quantity: 6, discount: -10.0),
        PaymentInstallment(quantity: 12, discount: -15.0),
      ],
    ),
    PaymentCardType(
      type: 'mastercard',
      description: 'Mastercard',
      installments: [
        PaymentInstallment(quantity: 1, discount: 0.0),
        PaymentInstallment(quantity: 3, discount: -5.84),
        PaymentInstallment(quantity: 6, discount: -12.0),
        PaymentInstallment(quantity: 12, discount: -18.0),
      ],
    ),
    PaymentCardType(
      type: 'amex',
      description: 'American Express',
      installments: [
        PaymentInstallment(quantity: 1, discount: -2.0),
        PaymentInstallment(quantity: 3, discount: -8.0),
        PaymentInstallment(quantity: 6, discount: -14.0),
      ],
    ),
    PaymentCardType(
      type: 'naranja',
      description: 'Naranja',
      installments: [
        PaymentInstallment(quantity: 1, discount: 0.0),
        PaymentInstallment(quantity: 3, discount: -6.0),
        PaymentInstallment(quantity: 6, discount: -11.0),
        PaymentInstallment(quantity: 9, discount: -16.0),
      ],
    ),
  ],
};

PaymentMethod _applyMock(PaymentMethod pm) {
  if (!kPaymentMethodDiscountMockEnabled) return pm;

  final mockedDiscount = kPaymentMethodDiscountMockById[pm.id];
  final mockedCards = kPaymentMethodCardTypesMockById[pm.id];
  if (mockedDiscount == null && mockedCards == null) return pm;

  return pm.copyWith(
    discount: mockedDiscount ?? pm.discount,
    cardTypes: mockedCards ?? pm.cardTypes,
  );
}

List<PaymentMethod> applyPaymentMethodDiscountMock(
  List<PaymentMethod> methods,
) {
  if (!kPaymentMethodDiscountMockEnabled) return methods;
  return methods.map(_applyMock).toList(growable: false);
}

PaymentMethod applyPaymentMethodDiscountMockOne(PaymentMethod method) {
  return _applyMock(method);
}
