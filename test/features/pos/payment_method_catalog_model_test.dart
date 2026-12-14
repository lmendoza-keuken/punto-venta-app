import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/data/models/payment_method_model.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

void main() {
  test('GET payment_methods parses method and installment weekdays', () {
    final cash = PaymentMethodModel.fromJson({
      'id': 1,
      'description': 'Pagos en Efectivo',
      'short_description': 'EFECTIVO',
      'deleted_at': null,
      'discount': 10,
      'discount_enabled_weekdays': [1, 2, 3, 4, 5],
      'discount_mode': 'footer',
    }).toEntity();

    expect(cash.id, 1);
    expect(cash.discount, 10);
    expect(cash.discountEnabledWeekdays, [1, 2, 3, 4, 5]);
    expect(cash.adjustmentDisplayMode, PaymentAdjustmentDisplayMode.footer);
    expect(cash.effectiveDiscount(DateTime(2026, 12, 14)), 10); // Monday
    expect(cash.effectiveDiscount(DateTime(2026, 12, 19)), 0); // Saturday

    final credit = PaymentMethodModel.fromJson({
      'id': 2,
      'description': 'Tarjetas de Credito',
      'short_description': 'TARJETA',
      'deleted_at': null,
      'discount': 0,
      'discount_enabled_weekdays': [],
      'discount_mode': 'itemInline',
      'card_types': [
        {
          'type': 'visa',
          'description': 'Visa',
          'installments': [
            {
              'quantity': 1,
              'discount': 0,
              'discount_enabled_weekdays': [1, 3, 5],
            },
            {
              'quantity': 3,
              'discount': -10,
              'discount_enabled_weekdays': [2, 4, 6, 7],
            },
          ],
        },
      ],
    }).toEntity();

    expect(credit.discountEnabledWeekdays, isEmpty);
    expect(
      credit.adjustmentDisplayMode,
      PaymentAdjustmentDisplayMode.itemInline,
    );
    expect(credit.cardTypes, hasLength(1));
    expect(credit.cardTypes!.first.type, 'visa');
    final three = credit.cardTypes!.first.installments.last;
    expect(three.quantity, 3);
    expect(three.discount, -10);
    expect(three.discountEnabledWeekdays, [2, 4, 6, 7]);

    final selected = credit.copyWith(
      selectedCardType: credit.cardTypes!.first,
      selectedInstallment: three,
    );
    expect(selected.effectiveDiscount(DateTime(2026, 12, 15)), -10); // Tuesday
    expect(selected.effectiveDiscount(DateTime(2026, 12, 14)), 0); // Monday

    final qr = PaymentMethodModel.fromJson({
      'id': 999,
      'description': 'QR Mercadopago',
      'short_description': 'QR-MEPA',
      'deleted_at': null,
      'discount': 0,
      'discount_enabled_weekdays': [],
      'qr_type': 'MP',
    }).toEntity();

    expect(qr.qrType, QrType.mp);
    expect(qr.discountEnabledWeekdays, isEmpty);
    expect(qr.adjustmentDisplayMode, isNull);
  });

  test('GET payment_methods accepts camelCase discountMode', () {
    final cash = PaymentMethodModel.fromJson({
      'id': 1,
      'description': 'Pagos en Efectivo',
      'short_description': 'EFECTIVO',
      'deleted_at': null,
      'discountMode': 'itemLevel',
    }).toEntity();

    expect(cash.adjustmentDisplayMode, PaymentAdjustmentDisplayMode.itemLevel);
  });

  test('GET payment_methods parses is_card S and N', () {
    final credit = PaymentMethodModel.fromJson({
      'id': 2,
      'description': 'Tarjetas de Credito',
      'short_description': 'TARJETA',
      'deleted_at': null,
      'is_card': 'S',
      'discount': 0.0,
      'discount_mode': 'footer',
      'discount_enabled_weekdays': [],
    }).toEntity();

    expect(credit.isCard, isTrue);
    expect(credit.showsCardTypesAdmin, isTrue);

    final cash = PaymentMethodModel.fromJson({
      'id': 1,
      'description': 'Pagos en Efectivo',
      'short_description': 'EFECTIVO',
      'deleted_at': null,
      'is_card': 'N',
    }).toEntity();

    expect(cash.isCard, isFalse);
    expect(cash.showsCardTypesAdmin, isFalse);
  });

  test('GET payment_methods parses is_enabled and deleted_at', () {
    final enabled = PaymentMethodModel.fromJson({
      'id': 1,
      'description': 'Pagos en Efectivo',
      'short_description': 'EFECTIVO',
      'deleted_at': null,
      'is_enabled': true,
    }).toEntity();
    expect(enabled.isEnabled, isTrue);
    expect(enabled.isDeleted, isFalse);
    expect(enabled.isAvailableForCheckout, isTrue);

    final disabled = PaymentMethodModel.fromJson({
      'id': 1,
      'description': 'Pagos en Efectivo',
      'short_description': 'EFECTIVO',
      'deleted_at': null,
      'isEnabled': false,
    }).toEntity();
    expect(disabled.isEnabled, isFalse);
    expect(disabled.isAvailableForCheckout, isFalse);

    final deleted = PaymentMethodModel.fromJson({
      'id': 3,
      'description': 'Debito',
      'short_description': 'T.DEBITO',
      'deleted_at': '2026-01-01T00:00:00',
      'is_enabled': true,
    }).toEntity();
    expect(deleted.isDeleted, isTrue);
    expect(deleted.isEnabled, isTrue);
    expect(deleted.isAvailableForCheckout, isFalse);

    final omitted = PaymentMethodModel.fromJson({
      'id': 1,
      'description': 'Pagos en Efectivo',
      'short_description': 'EFECTIVO',
      'deleted_at': null,
    }).toEntity();
    expect(omitted.isEnabled, isTrue);
  });
}
