import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';

/// How payment-method discount/surcharge is rendered on the printed ticket.
///
/// Fuente: preferencia **por medio de pago** (Configurar Métodos de Pago).
/// Descuento y recargo usan el **mismo** modo.
enum PaymentAdjustmentDisplayMode {
  /// Precios de ítem sin tocar; línea al pie + detalle bajo el método de pago.
  footer,

  /// El desc./recargo se absorbe en el monto del ítem (precio ya ajustado).
  itemInline,

  /// Línea de desc./recargo prorrateada debajo de cada ítem + resumen al pie.
  itemLevel,
}

extension PaymentAdjustmentDisplayModeX on PaymentAdjustmentDisplayMode {
  String get storageValue => name;

  String get label {
    switch (this) {
      case PaymentAdjustmentDisplayMode.footer:
        return 'Al pie (y detalle del método)';
      case PaymentAdjustmentDisplayMode.itemInline:
        return 'En el monto del ítem';
      case PaymentAdjustmentDisplayMode.itemLevel:
        return 'Debajo del ítem';
    }
  }

  String get helperText {
    switch (this) {
      case PaymentAdjustmentDisplayMode.footer:
        return 'Una línea al pie y el monto bajo el método de pago';
      case PaymentAdjustmentDisplayMode.itemInline:
        return 'El precio del ítem ya incluye el descuento o recargo';
      case PaymentAdjustmentDisplayMode.itemLevel:
        return 'Línea de descuento/recargo debajo de cada producto';
    }
  }

  static PaymentAdjustmentDisplayMode fromStorage(
    String? value, {
    PaymentAdjustmentDisplayMode fallback =
        PaymentAdjustmentDisplayMode.itemLevel,
  }) {
    if (value == null || value.isEmpty) return fallback;
    for (final mode in PaymentAdjustmentDisplayMode.values) {
      if (mode.name == value) return mode;
    }
    return fallback;
  }

  /// Modo efectivo del ticket: el del medio con mayor |ajuste| aproximado.
  static PaymentAdjustmentDisplayMode resolveFromPayments(
    List<PaymentMethod> payments, {
    PaymentAdjustmentDisplayMode fallback =
        kDefaultPaymentAdjustmentDisplayMode,
  }) {
    PaymentMethod? best;
    var bestAbs = -1.0;

    for (final pm in payments) {
      final discount = pm.effectiveDiscount() ?? 0.0;
      if (discount == 0) continue;
      final amount = pm.amount ?? 0.0;
      final abs = (amount * discount / 100.0).abs();
      if (abs > bestAbs || best == null) {
        bestAbs = abs;
        best = pm;
      }
    }

    return best?.adjustmentDisplayMode ?? fallback;
  }
}

/// Default si el medio aún no tiene preferencia guardada.
const kDefaultPaymentAdjustmentDisplayMode =
    PaymentAdjustmentDisplayMode.itemLevel;

/// Días ISO [DateTime.weekday]: 1 = lunes … 7 = domingo.
const List<int> kAllWeekdays = [1, 2, 3, 4, 5, 6, 7];

const Map<int, String> kWeekdayShortLabels = {
  1: 'L',
  2: 'M',
  3: 'X',
  4: 'J',
  5: 'V',
  6: 'S',
  7: 'D',
};

/// Preferencias locales de desc./recargo por medio de pago.
class PaymentMethodAdjustmentLocalPrefs {
  final PaymentAdjustmentDisplayMode displayMode;
  /// Días en que aplica el % (vacío = nunca). Default: todos.
  final List<int> enabledWeekdays;

  const PaymentMethodAdjustmentLocalPrefs({
    this.displayMode = kDefaultPaymentAdjustmentDisplayMode,
    this.enabledWeekdays = kAllWeekdays,
  });

  bool isEnabledOn(DateTime date) {
    if (enabledWeekdays.isEmpty) return false;
    return enabledWeekdays.contains(date.weekday);
  }

  /// Aplica modo + días locales al medio (fuente de verdad en cobro/ticket).
  PaymentMethod applyTo(PaymentMethod pm) {
    return pm.copyWith(
      adjustmentDisplayMode: displayMode,
      discountEnabledWeekdays: List<int>.from(enabledWeekdays),
    );
  }

  Map<String, dynamic> toJson() => {
        'displayMode': displayMode.storageValue,
        'enabledWeekdays': enabledWeekdays,
      };

  factory PaymentMethodAdjustmentLocalPrefs.fromJson(dynamic raw) {
    // Formato viejo: solo string del modo.
    if (raw is String) {
      return PaymentMethodAdjustmentLocalPrefs(
        displayMode: PaymentAdjustmentDisplayModeX.fromStorage(raw),
      );
    }
    if (raw is! Map) {
      return const PaymentMethodAdjustmentLocalPrefs();
    }
    final map = Map<String, dynamic>.from(raw);
    final daysRaw = map['enabledWeekdays'];
    List<int> days = kAllWeekdays;
    if (daysRaw is List) {
      days = daysRaw
          .map((e) => (e as num).toInt())
          .where((d) => d >= 1 && d <= 7)
          .toList();
    }
    return PaymentMethodAdjustmentLocalPrefs(
      displayMode: PaymentAdjustmentDisplayModeX.fromStorage(
        map['displayMode']?.toString(),
      ),
      enabledWeekdays: days,
    );
  }
}
