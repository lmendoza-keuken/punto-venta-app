import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/domain/entities/dispose_reason.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/dispose_reason_list.dart';

void main() {
  const reason = DisposeReason(
    id: 1,
    description: 'Mercadería vencida',
    code: 'VEN',
  );

  testWidgets('dispose reason tile shows code, description and delete', (
    tester,
  ) async {
    var deleted = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DisposeReasonTile(
            reason: reason,
            onDelete: () => deleted = true,
          ),
        ),
      ),
    );

    expect(find.text('VEN'), findsOneWidget);
    expect(find.text('Mercadería vencida'), findsOneWidget);
    expect(find.text('Código VEN'), findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar'));
    await tester.pump();
    expect(deleted, isTrue);
  });

  testWidgets('add reason button is tappable', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DisposeReasonAddButton(onPressed: () => tapped = true),
        ),
      ),
    );

    expect(find.text('Nuevo motivo'), findsOneWidget);
    await tester.tap(find.text('Nuevo motivo'));
    await tester.pump();
    expect(tapped, isTrue);
  });
}
