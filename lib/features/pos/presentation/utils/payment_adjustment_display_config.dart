import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';

/// How payment-method discount/surcharge is rendered on the printed ticket.
///
/// Fuente: `discount_mode` de `GET payment_methods/` (caja) y
/// `configuration/payment_methods/v2` (settings). Preferencia **por medio**.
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

  static PaymentAdjustmentDisplayMode? tryFromStorage(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final mode in PaymentAdjustmentDisplayMode.values) {
      if (mode.name == value) return mode;
    }
    return null;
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

/// Etiquetas UI (diálogo de config).
const Map<int, String> kWeekdayShortLabels = {
  1: 'Lun',
  2: 'Mar',
  3: 'Mie',
  4: 'Jue',
  5: 'Vier',
  6: 'Sab',
  7: 'Dom',
};

/// Valores que viajan en `discount_enabled_weekdays` (GET/PUT config).
const Map<int, String> kWeekdayApiValues = {
  1: 'Mon',
  2: 'Tue',
  3: 'Wed',
  4: 'Thu',
  5: 'Fri',
  6: 'Sat',
  7: 'Sun',
};

const Map<String, int> kWeekdayApiToInt = {
  'Mon': 1,
  'Tue': 2,
  'Wed': 3,
  'Thu': 4,
  'Fri': 5,
  'Sat': 6,
  'Sun': 7,
};

/// GET config → modo de ticket. `null` si el backend no lo mandó.
PaymentAdjustmentDisplayMode? discountModeFromApi(dynamic raw) {
  if (raw == null) return null;
  return PaymentAdjustmentDisplayModeX.tryFromStorage(raw.toString());
}

String? discountModeToApi(PaymentAdjustmentDisplayMode? mode) =>
    mode?.storageValue;

/// GET config → ints internos. Acepta ints `[1…7]` (formato actual) o
/// strings `Mon`…`Sun` por compatibilidad.
List<int>? weekdaysFromApi(List<dynamic>? raw) {
  if (raw == null) return null;
  final days = <int>[];
  for (final e in raw) {
    if (e is num) {
      final d = e.toInt();
      if (d >= 1 && d <= 7) days.add(d);
      continue;
    }
    final key = e.toString().trim();
    final d = kWeekdayApiToInt[key];
    if (d != null) days.add(d);
  }
  days.sort();
  return days;
}

/// PUT config ← ints internos → strings API (`Mon`…).
List<String>? weekdaysToApi(List<int>? days) {
  if (days == null) return null;
  return [
    for (final d in days)
      if (kWeekdayApiValues.containsKey(d)) kWeekdayApiValues[d]!,
  ];
}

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

  /// Aplica modo de ticket local. Conserva días del catálogo si vinieron.
  PaymentMethod applyTo(PaymentMethod pm) {
    return pm.copyWith(
      adjustmentDisplayMode: displayMode,
      discountEnabledWeekdays:
          pm.discountEnabledWeekdays ?? List<int>.from(enabledWeekdays),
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
