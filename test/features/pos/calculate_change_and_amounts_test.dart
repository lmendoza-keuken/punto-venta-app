import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/confirmation_helpers.dart';

PaymentMethod _pm({
  required int id,
  required String description,
  double? amount,
  double? receivedAmount,
  double? discount,
}) {
  return PaymentMethod(
    id: id,
    description: description,
    shortDescription: description,
    deleteAt: '',
    amount: amount,
    receivedAmount: receivedAmount,
    discount: discount,
  );
}

void main() {
  group('calculateChangeAndAmounts hybrid UX', () {
    test('single cash + discount: paga con = total venta → cambio = descuento',
        () {
      const base = 38996.0;
      const discountPct = 9.35;
      final adjusted =
          ApplyPaymentMethodDiscountUseCase.applyToAmount(base, discountPct);
      final payments = [
        _pm(
          id: 1,
          description: 'Pagos en Efectivo',
          amount: base,
          receivedAmount: base, // Total venta
          discount: discountPct,
        ),
      ];

      final result = calculateChangeAndAmounts(
        payments,
        base,
        chargeTotal: adjusted,
      );

      expect(result.receivedAmount, base);
      expect(
        result.change,
        double.parse((base - adjusted).toStringAsFixed(2)),
      );
    });

    test('single cash + surcharge: paga con = total a cobrar → cambio 0', () {
      const base = 1000.0;
      const discountPct = -10.0; // recargo
      final adjusted =
          ApplyPaymentMethodDiscountUseCase.applyToAmount(base, discountPct);
      final payments = [
        _pm(
          id: 1,
          description: 'Pagos en Efectivo',
          amount: base,
          receivedAmount: adjusted,
          discount: discountPct,
        ),
      ];

      final result = calculateChangeAndAmounts(
        payments,
        base,
        chargeTotal: adjusted,
      );

      expect(result.change, 0.0);
      expect(result.receivedAmount, adjusted);
    });

    test(
        'multi: cash received = adjusted portion → discount is not vuelto',
        () {
      const baseTotal = 1000.0;
      final cash = _pm(
        id: 1,
        description: 'Efectivo',
        amount: 600,
        receivedAmount:
            ApplyPaymentMethodDiscountUseCase.applyToAmount(600, 10),
        discount: 10,
      );
      final card = _pm(
        id: 2,
        description: 'Tarjeta',
        amount: 400,
        discount: -5, // recargo
      );
      final payments = [cash, card];
      final adjustment = const ApplyPaymentMethodDiscountUseCase()(
        baseTotal: baseTotal,
        payments: payments,
      );

      final result = calculateChangeAndAmounts(
        payments,
        baseTotal,
        chargeTotal: adjustment.adjustedTotal,
      );

      // Recibido = cash adjusted + card adjusted = charge total → sin vuelto
      expect(result.change, 0.0);
      expect(result.receivedAmount, adjustment.adjustedTotal);
    });

    test('multi: cash overpay creates real change', () {
      const baseTotal = 1000.0;
      final cash = _pm(
        id: 1,
        description: 'Efectivo',
        amount: 600,
        receivedAmount: 700, // de más
        discount: 10,
      );
      final card = _pm(
        id: 2,
        description: 'Tarjeta',
        amount: 400,
        discount: 0,
      );
      final payments = [cash, card];
      final adjustment = const ApplyPaymentMethodDiscountUseCase()(
        baseTotal: baseTotal,
        payments: payments,
      );

      final result = calculateChangeAndAmounts(
        payments,
        baseTotal,
        chargeTotal: adjustment.adjustedTotal,
      );

      expect(result.change, greaterThan(0));
      expect(
        result.change,
        double.parse(
          (result.receivedAmount - adjustment.adjustedTotal).toStringAsFixed(2),
        ),
      );
    });
  });
}
