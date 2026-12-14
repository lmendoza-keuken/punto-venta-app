import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_adjustment_display_local_datasource.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PaymentAdjustmentDisplayLocalDataSourceImpl> _datasource(
  Map<String, dynamic> stored,
) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    'PAYMENT_ADJUSTMENT_DISPLAY_MODES',
    json.encode(stored),
  );
  return PaymentAdjustmentDisplayLocalDataSourceImpl(sharedPreferences: prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'confirmation hydrate keeps catalog weekdays over stale local days',
    () async {
      final ds = await _datasource({
        '1': {
          'displayMode': 'footer',
          'enabledWeekdays': [1, 2, 3, 4, 5, 6, 7],
        },
      });
      const cash = PaymentMethod(
        id: 1,
        description: 'Pagos en Efectivo',
        shortDescription: 'EFECTIVO',
        deleteAt: '',
        discount: 10,
        discountEnabledWeekdays: [1, 2, 3, 4, 5],
      );

      final hydrated = ds.hydrate(cash);

      expect(hydrated.discountEnabledWeekdays, [1, 2, 3, 4, 5]);
      expect(
        hydrated.adjustmentDisplayMode,
        PaymentAdjustmentDisplayMode.footer,
      );
      expect(hydrated.effectiveDiscount(DateTime(2026, 12, 14)), 10); // Monday
      expect(hydrated.effectiveDiscount(DateTime(2026, 12, 19)), 0); // Saturday
    },
  );

  test(
    'confirmation hydrate keeps installment weekdays from catalog',
    () async {
      final ds = await _datasource({
        '2': {
          'displayMode': 'itemLevel',
          'enabledWeekdays': [1, 2, 3, 4, 5, 6, 7],
        },
      });
      const installment = PaymentInstallment(
        quantity: 3,
        discount: -10,
        discountEnabledWeekdays: [2, 4, 6, 7],
      );
      const credit = PaymentMethod(
        id: 2,
        description: 'Tarjetas de Credito',
        shortDescription: 'TARJETA',
        deleteAt: '',
        discount: 0,
        discountEnabledWeekdays: [],
        cardTypes: [
          PaymentCardType(type: 'visa', installments: [installment]),
        ],
        selectedCardType: PaymentCardType(
          type: 'visa',
          installments: [installment],
        ),
        selectedInstallment: installment,
      );

      final hydrated = ds.hydrate(credit);

      expect(hydrated.hasCardTypes, isTrue);
      expect(hydrated.selectedInstallment?.discount, -10);
      expect(hydrated.selectedInstallment?.discountEnabledWeekdays, [
        2,
        4,
        6,
        7,
      ]);
      expect(
        hydrated.effectiveDiscount(DateTime(2026, 12, 15)),
        -10,
      ); // Tuesday
      expect(hydrated.effectiveDiscount(DateTime(2026, 12, 14)), 0); // Monday
    },
  );

  test(
    'confirmation hydrate prefers stamped ticket mode over local prefs',
    () async {
      final ds = await _datasource({
        '1': {
          'displayMode': 'footer',
          'enabledWeekdays': [1, 2, 3, 4, 5, 6, 7],
        },
      });
      const cash = PaymentMethod(
        id: 1,
        description: 'Pagos en Efectivo',
        shortDescription: 'EFECTIVO',
        deleteAt: '',
        discount: 10,
        adjustmentDisplayMode: PaymentAdjustmentDisplayMode.itemInline,
      );

      final hydrated = ds.hydrate(cash);

      expect(
        hydrated.adjustmentDisplayMode,
        PaymentAdjustmentDisplayMode.itemInline,
      );
    },
  );
}
