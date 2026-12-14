import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_adjustment_percent_field.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_settings_card.dart';

void main() {
  testWidgets('payment method card builds its body only after expand', (
    tester,
  ) async {
    final controller = TextEditingController(text: '10');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentMethodSettingsCard(
            paymentMethod: const PaymentMethod(
              id: 1,
              description: 'Efectivo',
              shortDescription: 'Efectivo',
              deleteAt: '',
            ),
            branches: const [],
            selectedBranchIds: const [],
            enabledWeekdays: kAllWeekdays,
            displayMode: kDefaultPaymentAdjustmentDisplayMode,
            onBranchesChanged: (_) {},
            onWeekdaysChanged: (_) {},
            onDisplayModeChanged: (_) {},
            discountController: controller,
            adjustmentKind: PaymentAdjustmentKind.discount,
            onAdjustmentKindChanged: (_) {},
            cardTypes: const [],
            onCardTypesChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Efectivo'), findsWidgets);
    expect(find.text('Sucursales'), findsNothing);
    expect(find.text('Descuento / recargo'), findsNothing);
    expect(tester.widget<Card>(find.byType(Card)).color, Colors.white);

    await tester.tap(find.text('Efectivo').first);
    await tester.pumpAndSettle();

    expect(
      tester.widget<Card>(find.byType(Card)).color,
      AppColors.primary.withValues(alpha: 0.08),
    );
    expect(find.text('Descuento / recargo'), findsOneWidget);
    expect(find.text('Sucursales'), findsOneWidget);
    expect(find.text('Días con descuento / recargo'), findsOneWidget);
  });

  testWidgets(
    'card method with installments hides method discount and weekday sections',
    (tester) async {
      final controller = TextEditingController(text: '0');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentMethodSettingsCard(
              paymentMethod: const PaymentMethod(
                id: 2,
                description: 'Crédito',
                shortDescription: 'Crédito',
                deleteAt: '',
              ),
              branches: const [],
              selectedBranchIds: const [],
              enabledWeekdays: kAllWeekdays,
              displayMode: kDefaultPaymentAdjustmentDisplayMode,
              onBranchesChanged: (_) {},
              onWeekdaysChanged: (_) {},
              onDisplayModeChanged: (_) {},
              discountController: controller,
              adjustmentKind: PaymentAdjustmentKind.discount,
              onAdjustmentKindChanged: (_) {},
              cardTypes: const [
                PaymentCardTypeAdmin(
                  paymentMethodId: 2,
                  type: 'visa',
                  description: 'Visa',
                  installments: [
                    PaymentInstallmentAdmin(
                      quantity: 1,
                      discount: 0,
                      discountEnabledWeekdays: [1, 2, 3, 4, 5],
                    ),
                  ],
                ),
              ],
              onCardTypesChanged: (_) {},
              initiallyExpanded: true,
            ),
          ),
        ),
      );

      expect(find.text('Tarjetas y cuotas'), findsOneWidget);
      expect(find.text('Descuento / recargo'), findsNothing);
      expect(find.text('Días con descuento / recargo'), findsNothing);
    },
  );
}
