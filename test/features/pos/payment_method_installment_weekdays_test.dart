import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_weekday_rules.dart';

void main() {
  test('cash uses method weekdays for effective discount', () {
    const cash = PaymentMethod(
      id: 1,
      description: 'Efectivo',
      shortDescription: 'Efectivo',
      deleteAt: '',
      discount: 10,
      discountEnabledWeekdays: [1],
    );

    expect(cash.effectiveDiscount(DateTime(2026, 12, 14)), 10); // Monday
    expect(cash.effectiveDiscount(DateTime(2026, 12, 15)), 0); // Tuesday
  });

  test('card installment uses its own weekdays, not method days', () {
    const installment = PaymentInstallment(
      quantity: 3,
      discount: -10,
      discountEnabledWeekdays: [1],
    );
    const card = PaymentMethod(
      id: 2,
      description: 'Crédito',
      shortDescription: 'Crédito',
      deleteAt: '',
      discount: 0,
      discountEnabledWeekdays: [],
      cardTypes: [
        PaymentCardType(type: 'visa', installments: [installment]),
      ],
      selectedInstallment: installment,
    );

    expect(card.usesInstallmentWeekdays, isTrue);
    expect(card.effectiveDiscount(DateTime(2026, 12, 14)), -10);
    expect(card.effectiveDiscount(DateTime(2026, 12, 15)), 0);
  });

  test('stamp keeps catalog installment weekdays when already present', () {
    const catalog = PaymentMethod(
      id: 2,
      description: 'Crédito',
      shortDescription: 'Crédito',
      deleteAt: '',
      cardTypes: [
        PaymentCardType(
          type: 'visa',
          installments: [
            PaymentInstallment(
              quantity: 1,
              discount: 0,
              discountEnabledWeekdays: [1, 3, 5],
            ),
            PaymentInstallment(
              quantity: 3,
              discount: -10,
              discountEnabledWeekdays: [2, 4, 6, 7],
            ),
          ],
        ),
      ],
    );
    const config = PaymentMethodConfig(
      paymentMethodId: 2,
      branchesSelected: [1],
      discountEnabledWeekdays: [],
      cardTypes: [
        PaymentCardTypeAdmin(
          paymentMethodId: 2,
          type: 'visa',
          installments: [
            PaymentInstallmentAdmin(
              quantity: 1,
              discount: 0,
              discountEnabledWeekdays: [1, 2, 3, 4, 5, 6, 7],
            ),
            PaymentInstallmentAdmin(
              quantity: 3,
              discount: -10,
              discountEnabledWeekdays: [1],
            ),
          ],
        ),
      ],
    );

    final stamped = stampPaymentMethodWeekdaysFromConfig(catalog, config);
    expect(
      stamped.cardTypes!.first.installments.first.discountEnabledWeekdays,
      [1, 3, 5],
    );
    expect(stamped.cardTypes!.first.installments.last.discountEnabledWeekdays, [
      2,
      4,
      6,
      7,
    ]);
  });

  test(
    'stamp copies v2 installment weekdays onto catalog cards without days',
    () {
      const catalog = PaymentMethod(
        id: 2,
        description: 'Crédito',
        shortDescription: 'Crédito',
        deleteAt: '',
        cardTypes: [
          PaymentCardType(
            type: 'visa',
            installments: [
              PaymentInstallment(quantity: 1, discount: 0),
              PaymentInstallment(quantity: 3, discount: -10),
            ],
          ),
        ],
      );
      const config = PaymentMethodConfig(
        paymentMethodId: 2,
        branchesSelected: [1],
        discountEnabledWeekdays: [],
        cardTypes: [
          PaymentCardTypeAdmin(
            paymentMethodId: 2,
            type: 'visa',
            installments: [
              PaymentInstallmentAdmin(
                quantity: 1,
                discount: 0,
                discountEnabledWeekdays: [1, 2, 3, 4, 5],
              ),
              PaymentInstallmentAdmin(
                quantity: 3,
                discount: -10,
                discountEnabledWeekdays: [1],
              ),
            ],
          ),
        ],
      );

      final stamped = stampPaymentMethodWeekdaysFromConfig(catalog, config);
      expect(
        stamped.cardTypes!.first.installments.first.discountEnabledWeekdays,
        [1, 2, 3, 4, 5],
      );
      expect(
        stamped.cardTypes!.first.installments.last.discountEnabledWeekdays,
        [1],
      );
    },
  );
}
