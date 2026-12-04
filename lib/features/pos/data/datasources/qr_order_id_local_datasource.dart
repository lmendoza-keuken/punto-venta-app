import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// TEMP MOCK — cache local ticketId → (paymentMethodId → orderId QR).
/// Solo usado con [kPvsQrMockEnabled]; en prod el back trae order_id en reportes.
abstract class QrOrderIdLocalDataSource {
  Future<void> save({
    required String ticketId,
    required int paymentMethodId,
    required String orderId,
  });

  Future<void> saveAll({
    required String ticketId,
    required Map<int, String> orderIdsByPaymentMethodId,
  });

  Future<String?> get({
    required String ticketId,
    required int paymentMethodId,
  });

  Future<Map<int, String>> getForTicket(String ticketId);
}

class QrOrderIdLocalDataSourceImpl implements QrOrderIdLocalDataSource {
  final SharedPreferences sharedPreferences;

  static const _storageKey = 'TICKET_QR_ORDER_IDS';

  QrOrderIdLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<void> save({
    required String ticketId,
    required int paymentMethodId,
    required String orderId,
  }) async {
    if (ticketId.isEmpty || orderId.isEmpty) return;
    final all = _readAll();
    final ticketMap = Map<String, dynamic>.from(
      (all[ticketId] as Map?)?.map((k, v) => MapEntry(k.toString(), v)) ??
          const <String, dynamic>{},
    );
    ticketMap[paymentMethodId.toString()] = orderId;
    all[ticketId] = ticketMap;
    await sharedPreferences.setString(_storageKey, jsonEncode(all));
  }

  @override
  Future<void> saveAll({
    required String ticketId,
    required Map<int, String> orderIdsByPaymentMethodId,
  }) async {
    if (ticketId.isEmpty || orderIdsByPaymentMethodId.isEmpty) return;
    final all = _readAll();
    final ticketMap = Map<String, dynamic>.from(
      (all[ticketId] as Map?)?.map((k, v) => MapEntry(k.toString(), v)) ??
          const <String, dynamic>{},
    );
    for (final entry in orderIdsByPaymentMethodId.entries) {
      if (entry.value.isEmpty) continue;
      ticketMap[entry.key.toString()] = entry.value;
    }
    if (ticketMap.isEmpty) return;
    all[ticketId] = ticketMap;
    await sharedPreferences.setString(_storageKey, jsonEncode(all));
  }

  @override
  Future<String?> get({
    required String ticketId,
    required int paymentMethodId,
  }) async {
    final forTicket = await getForTicket(ticketId);
    return forTicket[paymentMethodId];
  }

  @override
  Future<Map<int, String>> getForTicket(String ticketId) async {
    if (ticketId.isEmpty) return const {};
    final raw = _readAll()[ticketId];
    if (raw is! Map) return const {};
    final result = <int, String>{};
    raw.forEach((key, value) {
      final pmId = int.tryParse(key.toString());
      final orderId = value?.toString();
      if (pmId == null || orderId == null || orderId.isEmpty) return;
      result[pmId] = orderId;
    });
    return result;
  }

  Map<String, dynamic> _readAll() {
    final raw = sharedPreferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {}
    return <String, dynamic>{};
  }
}
