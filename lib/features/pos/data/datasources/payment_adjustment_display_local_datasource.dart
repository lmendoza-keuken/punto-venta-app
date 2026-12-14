import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

/// Preferencias locales de desc./recargo **por** medio de pago
/// (modo de ticket). Los días del cobro vienen de `GET payment_methods/`.
abstract class PaymentAdjustmentDisplayLocalDataSource {
  Future<Map<int, PaymentMethodAdjustmentLocalPrefs>> getPrefs();
  Future<Map<int, PaymentAdjustmentDisplayMode>> getModes();
  Future<PaymentAdjustmentDisplayMode> modeFor(int paymentMethodId);
  PaymentAdjustmentDisplayMode modeForSync(int paymentMethodId);
  PaymentMethodAdjustmentLocalPrefs prefsForSync(int paymentMethodId);

  /// Adjunta modo de ticket del medio o local. Conserva `%` y días del catálogo.
  PaymentMethod hydrate(PaymentMethod paymentMethod);

  Future<void> savePrefs(Map<int, PaymentMethodAdjustmentLocalPrefs> prefs);
  Future<void> saveModes(Map<int, PaymentAdjustmentDisplayMode> modes);
}

class PaymentAdjustmentDisplayLocalDataSourceImpl
    implements PaymentAdjustmentDisplayLocalDataSource {
  final SharedPreferences sharedPreferences;
  static const String _key = 'PAYMENT_ADJUSTMENT_DISPLAY_MODES';

  PaymentAdjustmentDisplayLocalDataSourceImpl({
    required this.sharedPreferences,
  });

  Map<int, PaymentMethodAdjustmentLocalPrefs> _decodePrefs(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return {};
      final result = <int, PaymentMethodAdjustmentLocalPrefs>{};
      decoded.forEach((key, value) {
        final id = int.tryParse(key.toString());
        if (id == null) return;
        result[id] = PaymentMethodAdjustmentLocalPrefs.fromJson(value);
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  @override
  Future<Map<int, PaymentMethodAdjustmentLocalPrefs>> getPrefs() async {
    return _decodePrefs(sharedPreferences.getString(_key));
  }

  @override
  Future<Map<int, PaymentAdjustmentDisplayMode>> getModes() async {
    final prefs = await getPrefs();
    return {for (final e in prefs.entries) e.key: e.value.displayMode};
  }

  @override
  Future<PaymentAdjustmentDisplayMode> modeFor(int paymentMethodId) async {
    return modeForSync(paymentMethodId);
  }

  @override
  PaymentMethodAdjustmentLocalPrefs prefsForSync(int paymentMethodId) {
    final all = _decodePrefs(sharedPreferences.getString(_key));
    return all[paymentMethodId] ?? const PaymentMethodAdjustmentLocalPrefs();
  }

  @override
  PaymentAdjustmentDisplayMode modeForSync(int paymentMethodId) {
    return prefsForSync(paymentMethodId).displayMode;
  }

  @override
  PaymentMethod hydrate(PaymentMethod paymentMethod) {
    final all = _decodePrefs(sharedPreferences.getString(_key));
    final local = all[paymentMethod.id];
    return paymentMethod.copyWith(
      adjustmentDisplayMode:
          paymentMethod.adjustmentDisplayMode ??
          local?.displayMode ??
          kDefaultPaymentAdjustmentDisplayMode,
      // Catálogo si vino; si no, prefs / todos.
      discountEnabledWeekdays:
          paymentMethod.discountEnabledWeekdays ??
          (local != null
              ? List<int>.from(local.enabledWeekdays)
              : kAllWeekdays),
    );
  }

  @override
  Future<void> savePrefs(
    Map<int, PaymentMethodAdjustmentLocalPrefs> prefs,
  ) async {
    final encoded = <String, dynamic>{
      for (final e in prefs.entries) e.key.toString(): e.value.toJson(),
    };
    await sharedPreferences.setString(_key, json.encode(encoded));
  }

  @override
  Future<void> saveModes(Map<int, PaymentAdjustmentDisplayMode> modes) async {
    final current = await getPrefs();
    final merged = <int, PaymentMethodAdjustmentLocalPrefs>{
      ...current,
      for (final e in modes.entries)
        e.key: PaymentMethodAdjustmentLocalPrefs(
          displayMode: e.value,
          enabledWeekdays: current[e.key]?.enabledWeekdays ?? kAllWeekdays,
        ),
    };
    await savePrefs(merged);
  }
}
