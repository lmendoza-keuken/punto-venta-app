import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';

PaymentMethod _pm({
  required int id,
  required String description,
  double? amount,
  double? discount,
}) {
  return PaymentMethod(
    id: id,
    description: description,
    shortDescription: description,
    deleteAt: '',
    amount: amount,
    discount: discount,
  );
}

void main() {
  const usecase = ApplyPaymentMethodDiscountUseCase();

  group('applyToAmount', () {
    test('null or zero discount keeps base', () {
      expect(ApplyPaymentMethodDiscountUseCase.applyToAmount(1000, null), 1000);
      expect(ApplyPaymentMethodDiscountUseCase.applyToAmount(1000, 0), 1000);
    });

    test('positive discount reduces amount', () {
      expect(ApplyPaymentMethodDiscountUseCase.applyToAmount(1000, 10), 900);
      expect(ApplyPaymentMethodDiscountUseCase.applyToAmount(400, 10), 360);
    });

    test('negative discount applies surcharge', () {
      expect(ApplyPaymentMethodDiscountUseCase.applyToAmount(1000, -15), 1150);
      expect(ApplyPaymentMethodDiscountUseCase.applyToAmount(600, -15), 690);
    });
  });

  group('baseFromAdjusted', () {
    test('round-trips with applyToAmount for discount and surcharge', () {
      const base = 20000.0;
      final discounted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        base,
        12.18,
      );
      expect(
        ApplyPaymentMethodDiscountUseCase.baseFromAdjusted(discounted, 12.18),
        closeTo(base, 0.02),
      );

      final surcharged = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        18244,
        -2.08,
      );
      expect(
        ApplyPaymentMethodDiscountUseCase.baseFromAdjusted(surcharged, -2.08),
        closeTo(18244, 0.02),
      );
    });
  });

  group('surchargeTaxFactor', () {
    test('zero net keeps factor 1', () {
      expect(
        ApplyPaymentMethodDiscountUseCase.surchargeTaxFactor(
          baseTotal: 1000,
          adjustedTotal: 1000,
          netAdjustment: 0,
        ),
        1.0,
      );
    });

    test('discount scales taxes down with adjusted/base', () {
      final factor = ApplyPaymentMethodDiscountUseCase.surchargeTaxFactor(
        baseTotal: 1000,
        adjustedTotal: 900,
        netAdjustment: -100,
      );
      expect(factor, closeTo(0.9, 0.0001));
      expect(
        ApplyPaymentMethodDiscountUseCase.scaleTaxAmount(200, factor),
        180,
      );
    });

    test('surcharge scales taxes with adjusted/base', () {
      final factor = ApplyPaymentMethodDiscountUseCase.surchargeTaxFactor(
        baseTotal: 1000,
        adjustedTotal: 1150,
        netAdjustment: 150,
      );
      expect(factor, closeTo(1.15, 0.0001));
      expect(
        ApplyPaymentMethodDiscountUseCase.scaleTaxAmount(200, factor),
        230,
      );
    });
  });

  group('call', () {
    test('single cash discount', () {
      final result = usecase(
        baseTotal: 1000,
        payments: [_pm(id: 1, description: 'Efectivo', amount: 1000, discount: 10)],
      );
      expect(result.adjustedTotal, 900);
      expect(result.netAdjustment, -100);
      expect(result.hasDiscount, isTrue);
      expect(result.hasSurcharge, isFalse);
    });

    test('single card surcharge', () {
      final result = usecase(
        baseTotal: 1000,
        payments: [
          _pm(id: 2, description: 'Tarjeta credito', amount: 1000, discount: -15),
        ],
      );
      expect(result.adjustedTotal, 1150);
      expect(result.netAdjustment, 150);
      expect(result.hasSurcharge, isTrue);
    });

    test('multi payment mixed discount and surcharge', () {
      final result = usecase(
        baseTotal: 1000,
        payments: [
          _pm(id: 1, description: 'Efectivo', amount: 400, discount: 10),
          _pm(id: 2, description: 'Tarjeta', amount: 600, discount: -15),
        ],
      );
      expect(result.payments[0].adjustedAmount, 360);
      expect(result.payments[1].adjustedAmount, 690);
      expect(result.adjustedTotal, 1050);
      expect(result.netAdjustment, 50);
      expect(result.netFactor, closeTo(1.05, 0.0001));
    });

    test('toAdjustedPaymentMethods sets amount to adjusted', () {
      final result = usecase(
        baseTotal: 1000,
        payments: [_pm(id: 1, description: 'Efectivo', amount: 1000, discount: 10)],
      );
      final mapped = usecase.toAdjustedPaymentMethods(result);
      expect(mapped.single.amount, 900);
      expect(mapped.single.discount, 10);
    });
  });
}
