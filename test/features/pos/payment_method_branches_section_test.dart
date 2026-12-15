import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_branches_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/primary_filter_chip.dart';

void main() {
  const branches = [
    Branch(
      id: 1,
      name: 'Suc. 1',
      afipAvailable: false,
      applyPerIibb: false,
      applyPerVat: false,
    ),
    Branch(
      id: 2,
      name: 'PuntoDeVenta',
      afipAvailable: false,
      applyPerIibb: false,
      applyPerVat: false,
    ),
  ];

  testWidgets('branch tap updates immediately without parent rebuild', (
    tester,
  ) async {
    var selected = <int>[1, 2];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentMethodBranchesSection(
            branches: branches,
            selectedBranchIds: selected,
            onChanged: (ids) => selected = ids,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sucursales'));
    await tester.pumpAndSettle();
    expect(find.text('Suc. 1, PuntoDeVenta'), findsOneWidget);

    await tester.tap(find.text('Suc. 1'));
    await tester.pump();
    expect(selected, [2]);
    expect(find.text('PuntoDeVenta'), findsWidgets);

    final remaining = tester.widget<PrimaryFilterChip>(
      find.widgetWithText(PrimaryFilterChip, 'PuntoDeVenta'),
    );
    expect(remaining.selected, isTrue);
  });

  testWidgets('disabled selected chip uses gray instead of primary', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PrimaryFilterChip(
            label: 'Suc. 1',
            selected: true,
            onSelected: null,
          ),
        ),
      ),
    );

    final chip = tester.widget<Material>(
      find
          .ancestor(of: find.text('Suc. 1'), matching: find.byType(Material))
          .first,
    );
    expect(chip.color, Colors.grey.shade500);
  });
}
