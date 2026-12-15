import 'package:flutter/foundation.dart';

/// Flags de features de la app (visibilidad / gating temporal).
class FeatureFlags {
  FeatureFlags._();

  /// Si es `true`, se muestra la opción de Alta de usuario en el sidebar.
  static const bool showUserRegistration = true;

  /// Validación OCR de fotos de DNI en el alta PVS (Android/iOS).
  static const bool enablePvsDniOcr = false;

  /// Validación OCR de fecha de emisión en constancias del alta PVS.
  static const bool enablePvsCertificateOcr = false;

  /// Botón debug para borrar solicitud PVS (Firestore + Storage). Solo en debug.
  static bool get enablePvsRegistrationDebugClear => kDebugMode;

  /// TEMP QA: el POS entra con caja abierta, sin el diálogo de abrir caja.
  /// Volver a `false` después de la prueba.
  static const bool skipOpenCashRegisterForQa = false;
}
