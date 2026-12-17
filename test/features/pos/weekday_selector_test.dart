import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/weekday_selector.dart';

Widget _harness({required Widget child}) {
  return MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('es'), Locale('en')],
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('weekday selector shows a 7-day strip and toggles a day', (
    tester,
  ) async {
    var selected = List<int>.from(kAllWeekdays);

    await tester.pumpWidget(
      _harness(
        child: StatefulBuilder(
          builder: (context, setState) {
            return SizedBox(
              width: 360,
              child: WeekdaySelector(
                selectedDays: selected,
                onChanged: (days) => setState(() => selected = days),
              ),
            );
          },
        ),
      ),
    );

    expect(find.text('Los 7 días habilitados'), findsOneWidget);

    final context = tester.element(find.byType(WeekdaySelector));
    final mondayLabel = weekdayNarrowLabel(context, DateTime.monday);
    for (final day in orderedWeekdaysForDevice(context)) {
      expect(find.text(weekdayNarrowLabel(context, day)), findsOneWidget);
    }

    final selectedCell = tester.widget<Material>(
      find
          .ancestor(of: find.text(mondayLabel), matching: find.byType(Material))
          .first,
    );
    expect(selectedCell.color, AppColors.primary);

    await tester.tap(find.text(mondayLabel));
    await tester.pump();
    expect(selected.contains(DateTime.monday), isFalse);
    expect(find.text('6 de 7 días habilitados'), findsOneWidget);

    await tester.tap(find.text('Ninguno'));
    await tester.pump();
    expect(selected, isEmpty);
    expect(find.text('Ningún día habilitado'), findsOneWidget);

    await tester.tap(find.text('Todos'));
    await tester.pump();
    expect(selected, kAllWeekdays);
  });

  testWidgets('day tap updates immediately without parent rebuild', (
    tester,
  ) async {
    final selected = List<int>.from(kAllWeekdays);

    await tester.pumpWidget(
      _harness(
        child: SizedBox(
          width: 360,
          child: WeekdaySelector(
            selectedDays: selected,
            onChanged: (days) {
              selected
                ..clear()
                ..addAll(days);
            },
          ),
        ),
      ),
    );

    final context = tester.element(find.byType(WeekdaySelector));
    final mondayLabel = weekdayNarrowLabel(context, DateTime.monday);

    await tester.tap(find.text(mondayLabel));
    await tester.pump();
    expect(selected.contains(DateTime.monday), isFalse);
    expect(find.text('6 de 7 días habilitados'), findsOneWidget);
  });
}
