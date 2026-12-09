import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/run_payment_method_cycle_usecase.dart';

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
  const cycle = RunPaymentMethodCycleUseCase();

  group('runOne', () {
    test('single cash + discount: received = adjusted (Total a cobrar)', () {
      const sale = 38996.0;
      const discountPct = 9.35;
      final adjusted =
          ApplyPaymentMethodDiscountUseCase.applyToAmount(sale, discountPct);

      final result = cycle.runOne(
        payment: _pm(
          id: 1,
          description: 'Pagos en Efectivo',
          amount: sale,
          discount: discountPct,
        ),
        baseAmount: sale,
        saleBaseTotal: sale,
        isOnlyMethod: true,
        presetReceived: true,
      );

      expect(result.baseAmount, sale);
      expect(result.adjustedAmount, adjusted);
      expect(result.receivedAmount, adjusted);
      expect(result.change, 0.0);
    });

    test('single cash + surcharge: received = adjusted, change 0', () {
      const sale = 1000.0;
      const discountPct = -10.0;
      final adjusted =
          ApplyPaymentMethodDiscountUseCase.applyToAmount(sale, discountPct);

      final result = cycle.runOne(
        payment: _pm(
          id: 1,
          description: 'Efectivo',
          amount: sale,
          discount: discountPct,
        ),
        baseAmount: sale,
        saleBaseTotal: sale,
        isOnlyMethod: true,
        presetReceived: true,
      );

      expect(result.receivedAmount, adjusted);
      expect(result.change, 0.0);
    });

    test('non-cash: no received, adjusted from base', () {
      final result = cycle.runOne(
        payment: _pm(
          id: 2,
          description: 'Tarjeta',
          amount: 500,
          discount: -10,
        ),
        baseAmount: 500,
        saleBaseTotal: 1000,
        isOnlyMethod: false,
        presetReceived: true,
      );

      expect(result.receivedAmount, isNull);
      expect(result.adjustedAmount, 550);
      expect(result.payment.amount, 500);
    });
  });

  group('call batch', () {
    test('multi: sum bases = venta, sum adjusted = cobrar; cash received = adjusted',
        () {
      const sale = 38244.0;
      final payments = [
        _pm(
          id: 1,
          description: 'Tarjetas de Debito',
          amount: 20000,
          discount: -10.92,
        ),
        _pm(
          id: 2,
          description: 'Tarjetas de Credito',
          amount: 18244,
          discount: -9.12,
        ),
      ];

      final batch = cycle(
        payments: payments,
        saleBaseTotal: sale,
        presetCashReceived: true,
      );

      final sumBase = batch.cycles.fold<double>(
        0,
        (s, c) => s + c.baseAmount,
      );
      expect(sumBase, sale);
      expect(batch.adjustedTotal, batch.cycles.fold<double>(
        0,
        (s, c) => s + c.adjustedAmount,
      ));
      expect(
        batch.netAdjustment,
        ApplyPaymentMethodDiscountUseCase.round2(
          batch.adjustedTotal - sale,
        ),
      );
    });

    test('multi cash: preset received = adjusted portion', () {
      final batch = cycle(
        payments: [
          _pm(
            id: 1,
            description: 'Efectivo',
            amount: 600,
            discount: 10,
          ),
          _pm(
            id: 2,
            description: 'Tarjeta',
            amount: 400,
            discount: -5,
          ),
        ],
        saleBaseTotal: 1000,
        presetCashReceived: true,
      );

      final cash = batch.cycles.first;
      expect(cash.receivedAmount, cash.adjustedAmount);
      expect(batch.change, 0.0);
    });

    test('presetCashReceived false keeps edited cash received', () {
      final batch = cycle(
        payments: [
          _pm(
            id: 1,
            description: 'Efectivo',
            amount: 1000,
            receivedAmount: 1200,
            discount: 10,
          ),
        ],
        saleBaseTotal: 1000,
        presetCashReceived: false,
      );

      expect(batch.payments.single.receivedAmount, 1200);
      expect(batch.change, greaterThan(0));
    });
  });
}
