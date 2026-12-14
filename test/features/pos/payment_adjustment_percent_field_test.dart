import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_adjustment_percent_field.dart';

void main() {
  test('fromSigned maps negative values to surcharge', () {
    expect(
      PaymentAdjustmentKindX.fromSigned(10),
      PaymentAdjustmentKind.discount,
    );
    expect(
      PaymentAdjustmentKindX.fromSigned(-5),
      PaymentAdjustmentKind.surcharge,
    );
    expect(
      PaymentAdjustmentKindX.fromSigned(0),
      PaymentAdjustmentKind.discount,
    );
  });

  test('applyTo keeps discount positive and surcharge negative', () {
    expect(PaymentAdjustmentKind.discount.applyTo(10), 10);
    expect(PaymentAdjustmentKind.surcharge.applyTo(5), -5);
    expect(PaymentAdjustmentKind.surcharge.applyTo(0), 0);
  });

  test('formatAbsolutePercent shows the unsigned value', () {
    expect(formatAbsolutePercent(-10), '10');
    expect(formatAbsolutePercent(7.5), '7.5');
  });

  testWidgets('selector switches discount and surcharge', (tester) async {
    var kind = PaymentAdjustmentKind.discount;
    final controller = TextEditingController(text: '10');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return PaymentAdjustmentPercentField(
                controller: controller,
                kind: kind,
                onKindChanged: (value) => setState(() => kind = value),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Descuento'), findsOneWidget);
    expect(find.text('Recargo'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);

    final selectedButton = tester.widget<Material>(
      find
          .ancestor(of: find.text('Descuento'), matching: find.byType(Material))
          .first,
    );
    expect(selectedButton.color, AppColors.primary);

    await tester.tap(find.text('Recargo'));
    await tester.pump();
    expect(kind, PaymentAdjustmentKind.surcharge);

    controller.dispose();
  });

  testWidgets('kind tap updates immediately without parent rebuild', (
    tester,
  ) async {
    var kind = PaymentAdjustmentKind.discount;
    final controller = TextEditingController(text: '5');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentAdjustmentPercentField(
            controller: controller,
            kind: kind,
            onKindChanged: (value) => kind = value,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Recargo'));
    await tester.pump();
    expect(kind, PaymentAdjustmentKind.surcharge);

    final selectedButton = tester.widget<Material>(
      find
          .ancestor(of: find.text('Recargo'), matching: find.byType(Material))
          .first,
    );
    expect(selectedButton.color, AppColors.primary);

    controller.dispose();
  });
}
