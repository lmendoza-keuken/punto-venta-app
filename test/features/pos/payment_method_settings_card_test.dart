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
      AppColors.primary.withValues(alpha: 0.03),
    );
    expect(find.text('Descuento / recargo'), findsOneWidget);
    expect(find.text('Descuento 10%'), findsOneWidget);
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
                isCard: true,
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

  testWidgets('hides card types admin when is_card is N', (tester) async {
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
              isCard: false,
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
                paymentMethodId: 1,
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

    expect(find.text('Tarjetas y cuotas'), findsNothing);
    expect(find.text('Descuento / recargo'), findsOneWidget);
    expect(find.text('Descuento 10%'), findsOneWidget);
    expect(find.text('Días con descuento / recargo'), findsOneWidget);
  });

  testWidgets('shows card types admin when is_card is S', (tester) async {
    final controller = TextEditingController(text: '0');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentMethodSettingsCard(
            paymentMethod: const PaymentMethod(
              id: 2,
              description: 'Tarjetas de Credito',
              shortDescription: 'TARJETA',
              deleteAt: '',
              isCard: true,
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
            initiallyExpanded: true,
          ),
        ),
      ),
    );

    expect(find.text('Tarjetas y cuotas'), findsOneWidget);
  });

  testWidgets('discount section subtitle says Configurar when percent is 0', (
    tester,
  ) async {
    final controller = TextEditingController(text: '0');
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
            initiallyExpanded: true,
          ),
        ),
      ),
    );

    expect(find.text('Descuento / recargo'), findsOneWidget);
    expect(find.text('Configurar'), findsOneWidget);
  });

  testWidgets('duplicate installment shows warning inside the cuota dialog', (
    tester,
  ) async {
    final controller = TextEditingController(text: '0');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PaymentMethodSettingsCard(
              paymentMethod: const PaymentMethod(
                id: 2,
                description: 'Tarjetas de Credito',
                shortDescription: 'TARJETA',
                deleteAt: '',
                isCard: true,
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
      ),
    );

    await tester.tap(find.text('Tarjetas y cuotas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar cuota'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    expect(find.text('Nueva cuota'), findsOneWidget);
    expect(
      find.text('Esa cantidad de cuotas ya existe en la tarjeta'),
      findsOneWidget,
    );
    expect(find.text('1 cuota'), findsOneWidget);
  });

  testWidgets('enable switch notifies the parent', (tester) async {
    final controller = TextEditingController(text: '0');
    addTearDown(controller.dispose);
    bool? enabled;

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
            isMethodEnabled: true,
            onEnabledChanged: (value) => enabled = value,
          ),
        ),
      ),
    );

    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(enabled, isFalse);
  });

  testWidgets('deleted method is gray and cannot toggle the switch', (
    tester,
  ) async {
    final controller = TextEditingController(text: '0');
    addTearDown(controller.dispose);
    var toggled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PaymentMethodSettingsCard(
              paymentMethod: const PaymentMethod(
                id: 3,
                description: 'Tarjetas de Debito',
                shortDescription: 'T.DEBITO',
                deleteAt: '2026-01-01',
                isEnabled: true,
                isCard: false,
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
              isMethodEnabled: true,
              onEnabledChanged: (_) => toggled = true,
              initiallyExpanded: true,
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('Dado de baja'), findsOneWidget);
    expect(tester.widget<Card>(find.byType(Card)).color, Colors.grey.shade200);
    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isFalse);
    expect(switchWidget.onChanged, isNull);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(toggled, isFalse);

    expect(find.text('Descuento / recargo'), findsOneWidget);
    final percentIcon = tester.widget<Icon>(find.byIcon(Icons.percent));
    expect(percentIcon.color, Colors.grey.shade600);
  });
}
