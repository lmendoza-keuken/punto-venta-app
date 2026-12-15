import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';

// =============================================================================
// TEMP MOCK — un medio del catálogo llega con `deleted_at` (dado de baja).
// Dejar [kPaymentMethodDeletedAtMockEnabled] en false después de la prueba.
// =============================================================================

const bool kPaymentMethodDeletedAtMockEnabled = false;

/// Preferir Cheques / BANCO. Si no está, se marca el último del response.
const int kPaymentMethodDeletedAtMockId = 4;
const String kPaymentMethodDeletedAtMockValue = '2026-12-14T00:00:00';

List<PaymentMethod> applyPaymentMethodDeletedAtMock(
  List<PaymentMethod> methods,
) {
  if (!kPaymentMethodDeletedAtMockEnabled || methods.isEmpty) return methods;

  var index = methods.indexWhere(
    (pm) => pm.id == kPaymentMethodDeletedAtMockId,
  );
  if (index < 0) {
    index = methods.indexWhere(
      (pm) => pm.shortDescription.toUpperCase() == 'BANCO',
    );
  }
  if (index < 0) index = methods.length - 1;

  return [
    for (var i = 0; i < methods.length; i++)
      i == index
          ? methods[i].copyWith(deleteAt: kPaymentMethodDeletedAtMockValue)
          : methods[i],
  ];
}
