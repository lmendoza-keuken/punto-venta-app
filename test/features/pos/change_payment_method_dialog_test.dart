import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/payment_method_dialogs.dart';

void main() {
  const cash = PaymentMethod(
    id: 1,
    description: 'Pagos en Efectivo',
    shortDescription: 'EFECTIVO',
    deleteAt: '',
  );
  const sixCuotas = PaymentInstallment(
    quantity: 6,
    discount: -15,
    discountEnabledWeekdays: [1, 2, 4, 6],
  );
  const threeCuotas = PaymentInstallment(
    quantity: 3,
    discount: -10,
    discountEnabledWeekdays: [2, 4, 6, 7],
  );
  const visa = PaymentCardType(
    type: 'visa',
    description: 'Visa',
    installments: [sixCuotas, threeCuotas],
  );
  const mastercard = PaymentCardType(
    type: 'mastercard',
    description: 'Mastercard',
    installments: [threeCuotas],
  );
  const credit = PaymentMethod(
    id: 2,
    description: 'Tarjetas de Credito',
    shortDescription: 'TARJETA',
    deleteAt: '',
    cardTypes: [visa, mastercard],
  );
  final selectedCredit = credit.copyWith(
    selectedCardType: visa,
    selectedInstallment: sixCuotas,
  );

  testWidgets(
    'change dialog lets reselect the same card method and pick other cuotas',
    (tester) async {
      PaymentMethod? changed;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: TextButton(
                  onPressed: () {
                    showChangePaymentMethodDialog(
                      context: context,
                      allMethods: const [cash, credit],
                      selectedPayments: [cash, selectedCredit],
                      replaceIndex: 1,
                      getPaymentMethodIcon: (_, _) => Icons.credit_card,
                      onMethodSelected: (pm) => changed = pm,
                    );
                  },
                  child: const Text('Cambiar'),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Cambiar'));
      await tester.pumpAndSettle();

      expect(find.text('Cambiar Método de Pago'), findsOneWidget);
      expect(find.text('Tarjetas de Credito'), findsOneWidget);

      await tester.tap(find.text('Tarjetas de Credito'));
      await tester.pumpAndSettle();

      expect(find.text('Tipo de tarjeta — TARJETA'), findsOneWidget);
      expect(find.byIcon(Icons.credit_card), findsWidgets);
      await tester.tap(find.text('Visa'));
      await tester.pumpAndSettle();

      expect(find.text('Cuotas — Visa'), findsOneWidget);
      expect(find.byIcon(Icons.payments_outlined), findsOneWidget);
      expect(find.text('Recargo 10.00% · Mar, Jue, Sab, Dom'), findsOneWidget);
      expect(find.text('+10.00%'), findsOneWidget);
      expect(find.text('+15.00%'), findsOneWidget);
      await tester.tap(find.text('3 cuotas'));
      await tester.pumpAndSettle();

      expect(changed, isNotNull);
      expect(changed!.id, 2);
      expect(changed!.selectedCardType?.type, 'visa');
      expect(changed!.selectedInstallment?.quantity, 3);
    },
  );
}
