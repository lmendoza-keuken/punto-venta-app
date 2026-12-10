import 'package:punto_venta_app/features/customer_display/domain/customer_display_qr.dart';
import 'package:punto_venta_app/features/customer_display/domain/customer_display_service.dart';
import 'package:punto_venta_app/features/customer_display/domain/customer_display_snapshot.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/cart/cart_state.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

/// Memoria corta del QR activo para que el binder no lo pise durante el polling.
class CustomerDisplayQrBridge {
  CustomerDisplayQrBridge._();

  static String? label;
  static String? payload;
  static String? detail;

  /// Monto cobrado por el QR activo (MP/PVS), puede ser parcial.
  static double? amount;
  static CustomerDisplayQrPhase phase = CustomerDisplayQrPhase.none;

  static void set({
    required String label,
    String? payload,
    String? detail,
    double? amount,
    CustomerDisplayQrPhase phase = CustomerDisplayQrPhase.ready,
  }) {
    CustomerDisplayQrBridge.label = label;
    CustomerDisplayQrBridge.payload = payload;
    CustomerDisplayQrBridge.detail = detail;
    if (amount != null) {
      CustomerDisplayQrBridge.amount = amount;
    }
    CustomerDisplayQrBridge.phase = phase;
  }

  static void clear() {
    label = null;
    payload = null;
    detail = null;
    amount = null;
    phase = CustomerDisplayQrPhase.none;
  }

  static bool get hasQr =>
      payload != null && payload!.trim().isNotEmpty;

  static bool get hasActivePhase =>
      phase != CustomerDisplayQrPhase.none;
}

/// Total a cobrar / neto de medios, para que sync de QR y binder no pierdan el ajuste.
class CustomerDisplayPaymentTotalsBridge {
  CustomerDisplayPaymentTotalsBridge._();

  static double? adjustedTotal;
  static double netAdjustment = 0;

  static void set({
    required double adjustedTotal,
    double netAdjustment = 0,
  }) {
    CustomerDisplayPaymentTotalsBridge.adjustedTotal = adjustedTotal;
    CustomerDisplayPaymentTotalsBridge.netAdjustment = netAdjustment;
  }

  static void clear() {
    adjustedTotal = null;
    netAdjustment = 0;
  }
}

/// Empuja estado de pago (con QR si aplica) a la pantalla cliente.
Future<void> syncCustomerDisplayPayment({
  required CartLoaded cart,
  required List<PaymentMethod> selectedPayments,
  double? adjustedTotal,
  double netAdjustment = 0,
  bool isProcessing = false,
  String? qrLabel,
  String? qrPayload,
  bool clearQr = false,
}) async {
  final service = di.sl<CustomerDisplayService>();
  if (!service.isEnabled) return;

  if (clearQr) {
    CustomerDisplayQrBridge.clear();
  }

  if (adjustedTotal != null) {
    CustomerDisplayPaymentTotalsBridge.set(
      adjustedTotal: adjustedTotal,
      netAdjustment: netAdjustment,
    );
  }

  final resolvedAdjusted =
      adjustedTotal ?? CustomerDisplayPaymentTotalsBridge.adjustedTotal;
  final resolvedNet = adjustedTotal != null
      ? netAdjustment
      : CustomerDisplayPaymentTotalsBridge.netAdjustment;

  final qrPayment = findCustomerDisplayQrPayment(selectedPayments);
  final resolvedLabel = clearQr
      ? null
      : (qrLabel ??
          CustomerDisplayQrBridge.label ??
          (qrPayment != null ? customerDisplayQrLabel(qrPayment) : null));
  final resolvedPayload = clearQr
      ? null
      : (qrPayload ?? CustomerDisplayQrBridge.payload);

  if (!clearQr &&
      resolvedLabel != null &&
      resolvedPayload != null &&
      resolvedPayload.trim().isNotEmpty) {
    CustomerDisplayQrBridge.set(
      label: resolvedLabel,
      payload: resolvedPayload,
      detail: CustomerDisplayQrBridge.detail,
      amount: CustomerDisplayQrBridge.amount,
      phase: CustomerDisplayQrBridge.phase == CustomerDisplayQrPhase.none
          ? CustomerDisplayQrPhase.ready
          : CustomerDisplayQrBridge.phase,
    );
  }

  final snapshot = CustomerDisplaySnapshot.fromCartLoaded(
    cart,
    mode: CustomerDisplayMode.payment,
    adjustedTotal: resolvedAdjusted,
    netAdjustment: resolvedNet,
    qrLabel: resolvedLabel,
    qrPayload: resolvedPayload,
    qrAmount: clearQr ? null : CustomerDisplayQrBridge.amount,
    qrPhase: clearQr
        ? CustomerDisplayQrPhase.none
        : CustomerDisplayQrBridge.phase,
    qrDetail: clearQr ? null : CustomerDisplayQrBridge.detail,
    isProcessing: isProcessing,
  );
  await service.sync(snapshot);
}

/// Sync inmediato cuando el POS genera / regenera el QR (MP o PVS).
Future<void> syncCustomerDisplayQr({
  required CartLoaded cart,
  required String label,
  required String payload,
  double? amount,
  CustomerDisplayQrPhase phase = CustomerDisplayQrPhase.ready,
}) async {
  final service = di.sl<CustomerDisplayService>();
  if (!service.isEnabled) return;
  if (payload.trim().isEmpty) return;

  CustomerDisplayQrBridge.set(
    label: label,
    payload: payload,
    amount: amount,
    phase: phase,
  );

  final snapshot = CustomerDisplaySnapshot.fromCartLoaded(
    cart,
    mode: CustomerDisplayMode.payment,
    adjustedTotal: CustomerDisplayPaymentTotalsBridge.adjustedTotal,
    netAdjustment: CustomerDisplayPaymentTotalsBridge.netAdjustment,
    qrLabel: label,
    qrPayload: payload,
    qrAmount: CustomerDisplayQrBridge.amount,
    qrPhase: phase,
  );
  await service.sync(snapshot);
}

/// Sync de fase del cobro QR (mismo switch que el confirmation panel).
///
/// En approved/rejected/expired se limpia el payload para cambiar de vista.
Future<void> syncCustomerDisplayQrPhase({
  required CartLoaded cart,
  required String label,
  required CustomerDisplayQrPhase phase,
  String? payload,
  String? detail,
  double? amount,
  /// MP pending oculta el QR; PVS pending lo mantiene.
  bool clearPayload = false,
}) async {
  final service = di.sl<CustomerDisplayService>();
  if (!service.isEnabled) return;

  final keepPayload = !clearPayload &&
      (phase == CustomerDisplayQrPhase.ready ||
          phase == CustomerDisplayQrPhase.pending);
  final resolvedPayload =
      keepPayload ? (payload ?? CustomerDisplayQrBridge.payload) : null;

  CustomerDisplayQrBridge.set(
    label: label,
    payload: resolvedPayload,
    detail: detail,
    amount: amount,
    phase: phase,
  );

  final snapshot = CustomerDisplaySnapshot.fromCartLoaded(
    cart,
    mode: CustomerDisplayMode.payment,
    adjustedTotal: CustomerDisplayPaymentTotalsBridge.adjustedTotal,
    netAdjustment: CustomerDisplayPaymentTotalsBridge.netAdjustment,
    qrLabel: label,
    qrPayload: resolvedPayload,
    qrAmount: CustomerDisplayQrBridge.amount,
    qrPhase: phase,
    qrDetail: detail,
  );
  await service.sync(snapshot);
}

/// Quita el QR de la vista cliente (cancelar / salir del paso QR).
Future<void> clearCustomerDisplayQr({
  required CartLoaded cart,
}) async {
  final service = di.sl<CustomerDisplayService>();
  if (!service.isEnabled) return;

  CustomerDisplayQrBridge.clear();

  final snapshot = CustomerDisplaySnapshot.fromCartLoaded(
    cart,
    mode: cart.items.isEmpty
        ? CustomerDisplayMode.idle
        : CustomerDisplayMode.payment,
    adjustedTotal: cart.items.isEmpty
        ? null
        : CustomerDisplayPaymentTotalsBridge.adjustedTotal,
    netAdjustment: cart.items.isEmpty
        ? 0
        : CustomerDisplayPaymentTotalsBridge.netAdjustment,
  );
  if (cart.items.isEmpty) {
    CustomerDisplayPaymentTotalsBridge.clear();
  }
  await service.sync(snapshot);
}
