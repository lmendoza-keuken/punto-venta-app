import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/customer_display/domain/customer_display_prefs.dart';
import 'package:punto_venta_app/features/customer_display/domain/customer_display_service.dart';
import 'package:punto_venta_app/features/customer_display/domain/customer_display_snapshot.dart';
import 'package:punto_venta_app/features/customer_display/presentation/customer_display_advertising.dart';
import 'package:punto_venta_app/features/customer_display/presentation/customer_display_sync.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/common/camera_lcd_coordinator.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/cart/cart_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/cart/cart_state.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/checkout/checkout_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/checkout/checkout_state.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/ui/ui_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/ui/ui_state.dart';
import 'package:punto_venta_app/injection_container.dart' as di;
import 'package:shared_preferences/shared_preferences.dart';

/// Sync cajero → pantalla cliente.
class CustomerDisplayBinder extends StatefulWidget {
  const CustomerDisplayBinder({super.key, required this.child});

  final Widget child;

  @override
  State<CustomerDisplayBinder> createState() => _CustomerDisplayBinderState();
}

class _CustomerDisplayBinderState extends State<CustomerDisplayBinder>
    with WidgetsBindingObserver {
  /// Pausa tras el último scan antes de IPC. Más alto = cajero más fluido;
  /// la vista cliente se actualiza un frame después del burst.
  static const _cartIdleDebounce = Duration(milliseconds: 90);

  /// Auto-cámara: coalescer bursts (gap SPI nativo ~280ms).
  static const _cartIdleDebounceWithCamera = Duration(milliseconds: 260);

  /// Tras ERR_BUSY: reintento corto fijo.
  static const _busyRetryDebounce = Duration(milliseconds: 380);

  /// Esperando start/init SubScreen (puede tardar varios segundos).
  static const _notStartedDebounce = Duration(milliseconds: 1500);

  int _busyFailStreak = 0;

  late final CustomerDisplayService _service;
  late final SharedPreferences _prefs;
  StreamSubscription<bool>? _enabledSub;
  Timer? _doneTimer;
  Timer? _cartIdleTimer;
  Timer? _lockScreenTimer;
  bool _holdingDone = false;
  bool _showingLockAd = false;
  bool _syncInFlight = false;
  bool _dirty = false;
  bool _forceNextSync = false;
  String? _pendingQrLabel;
  String? _pendingQrPayload;
  bool _pendingClearQr = false;
  CustomerDisplaySnapshot _lastSent = const CustomerDisplaySnapshot.idle();

  @override
  void initState() {
    super.initState();
    _service = di.sl<CustomerDisplayService>();
    _prefs = di.sl<SharedPreferences>();
    WidgetsBinding.instance.addObserver(this);
    _enabledSub = _service.enabledChanges.listen(_onEnabledChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!_service.isEnabled || !mounted) return;
    _forceNextSync = true;
    unawaited(_resumeDisplay());
  }

  Future<void> _resumeDisplay() async {
    try {
      await _service.start();
      if (!mounted) return;
      _requestSync(immediate: true);
    } catch (e, st) {
      AppLogger.error('CustomerDisplayBinder: resume falló', e, st);
    }
  }

  void _onEnabledChanged(bool enabled) {
    if (!enabled || !mounted) return;
    _requestSync(immediate: true);
  }

  Future<void> _bootstrap() async {
    try {
      if (!_service.isEnabled) {
        AppLogger.info(
          'CustomerDisplayBinder: pantalla cliente apagada en este equipo',
        );
        return;
      }
      await _service.start();
      if (!mounted) return;
      _requestSync(immediate: true);
    } catch (e, st) {
      AppLogger.error('CustomerDisplayBinder: bootstrap falló', e, st);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_enabledSub?.cancel());
    _doneTimer?.cancel();
    _cartIdleTimer?.cancel();
    _lockScreenTimer?.cancel();
    super.dispose();
  }

  bool get _isFacturando {
    final cart = context.read<CartBloc>().state;
    if (cart is CartLoaded && cart.items.isNotEmpty) return true;
    final ui = context.read<UiBloc>().state;
    if (ui is UiLoaded && ui.showConfirmationPanel) return true;
    final checkout = context.read<CheckoutBloc>().state;
    if (checkout is CheckoutProcessing) return true;
    return false;
  }

  void _scheduleLockScreen() {
    _lockScreenTimer?.cancel();
    if (!CustomerDisplayPrefs.advertisingEnabled) return;
    if (!_service.isEnabled || _holdingDone || !mounted) return;

    final seconds = CustomerDisplayPrefs.adIdleSeconds(_prefs);
    if (seconds <= 0) return;
    if (_isFacturando) {
      _showingLockAd = false;
      return;
    }

    _lockScreenTimer = Timer(Duration(seconds: seconds), () {
      if (!mounted || _holdingDone || _isFacturando) return;
      unawaited(_showLockAdvertising());
    });
  }

  Future<void> _showLockAdvertising() async {
    if (!CustomerDisplayPrefs.advertisingEnabled) return;
    if (!_service.isEnabled || !mounted) return;
    final snapshot = buildCustomerDisplayAdvertisingSnapshot(context);
    _showingLockAd = true;
    _lastSent = snapshot;
    try {
      await _service.sync(snapshot);
      AppLogger.info(
        'CustomerDisplayBinder: lock screen publicidad '
        '(${snapshot.adProducts.length} ofertas)',
      );
    } catch (e, st) {
      AppLogger.error('CustomerDisplayBinder: lock ad falló', e, st);
    }
  }

  void _requestSync({
    bool immediate = false,
    String? qrLabel,
    String? qrPayload,
    bool clearQr = false,
  }) {
    if (_holdingDone) return;
    if (!_service.isEnabled) return;

    // Cualquier actividad de caja saca la publicidad tipo bloqueo.
    if (_showingLockAd) {
      _showingLockAd = false;
    }
    _lockScreenTimer?.cancel();

    if (clearQr) {
      _pendingClearQr = true;
      _pendingQrLabel = null;
      _pendingQrPayload = null;
    } else {
      if (qrLabel != null) _pendingQrLabel = qrLabel;
      if (qrPayload != null) _pendingQrPayload = qrPayload;
    }

    _dirty = true;

    if (immediate) {
      _cartIdleTimer?.cancel();
      _kickFlush();
      return;
    }

    // Trailing-only: mientras sigue escaneando, reinicia el timer y no hace IPC.
    _cartIdleTimer?.cancel();
    final debounce = CameraLcdCoordinator.autoCameraActive
        ? _cartIdleDebounceWithCamera
        : _cartIdleDebounce;
    _cartIdleTimer = Timer(debounce, _kickFlush);
  }

  void _kickFlush() {
    if (!_dirty || _holdingDone) return;
    if (_syncInFlight) return;
    unawaited(_flushOnce());
  }

  Future<void> _flushOnce() async {
    if (!_dirty || _holdingDone || !mounted) return;
    if (_syncInFlight) return;

    _dirty = false;
    final clearQr = _pendingClearQr;
    if (clearQr) {
      _pendingClearQr = false;
      _pendingQrLabel = null;
      _pendingQrPayload = null;
      CustomerDisplayQrBridge.clear();
    }

    final qrLabel = clearQr
        ? null
        : (CustomerDisplayQrBridge.label ?? _pendingQrLabel);
    final qrPayload = clearQr
        ? null
        : (CustomerDisplayQrBridge.payload ?? _pendingQrPayload);
    final qrPhase = clearQr
        ? CustomerDisplayQrPhase.none
        : CustomerDisplayQrBridge.phase;
    final qrDetail = clearQr ? null : CustomerDisplayQrBridge.detail;

    final snapshot = _buildSnapshot(
      context.read<CartBloc>().state,
      qrLabel: qrLabel,
      qrPayload: qrPayload,
      qrPhase: qrPhase,
      qrDetail: qrDetail,
      clearQr: clearQr,
    );
    if (snapshot == null) {
      if (_dirty) _kickFlush();
      _scheduleLockScreen();
      return;
    }
    if (snapshot == _lastSent && !_forceNextSync) {
      if (_dirty) _kickFlush();
      _scheduleLockScreen();
      return;
    }
    _forceNextSync = false;

    _syncInFlight = true;
    var busyFail = false;
    var waitingStart = false;
    try {
      await _service.sync(snapshot);
      _lastSent = snapshot;
      _busyFailStreak = 0;
      CameraLcdCoordinator.reportLcdPaintOk();
    } on CustomerDisplaySupersededException {
      AppLogger.info('CustomerDisplayBinder: sync superseded → re-flush');
      _dirty = true;
      // El frame ganador sigue en el gate; forzar otro flush del latest.
      _forceNextSync = true;
    } on CustomerDisplayBusyException catch (e) {
      busyFail = true;
      _busyFailStreak++;
      _dirty = true;
      _forceNextSync = true;
      // Cámara quieta mientras reintentamos (si no, rearma y re-BUSY).
      CameraLcdCoordinator.beginBusyRecoverQuiet();
      if (_busyFailStreak == 1 || _busyFailStreak % 5 == 0) {
        AppLogger.info(
          'CustomerDisplayBinder: LCD BUSY code=${e.code} '
          'streak=$_busyFailStreak → retry ${_busyRetryDebounce.inMilliseconds}ms',
        );
      }
    } on StateError catch (e, st) {
      _dirty = true;
      _forceNextSync = true;
      waitingStart = e.message == 'customer_display_not_started';
      if (!waitingStart) {
        AppLogger.error('CustomerDisplayBinder: sync falló', e, st);
      }
    } catch (e, st) {
      AppLogger.error('CustomerDisplayBinder: sync falló', e, st);
      _dirty = true;
      _forceNextSync = true;
    } finally {
      _syncInFlight = false;
      if (_dirty) {
        _cartIdleTimer?.cancel();
        // not_started: no martillar cada 90ms mientras init SPI corre 5–10s.
        final debounce = busyFail
            ? _busyRetryDebounce
            : waitingStart
                ? _notStartedDebounce
                : (CameraLcdCoordinator.autoCameraActive
                    ? _cartIdleDebounceWithCamera
                    : _cartIdleDebounce);
        _cartIdleTimer = Timer(debounce, _kickFlush);
      } else {
        _scheduleLockScreen();
      }
    }
  }

  CustomerDisplaySnapshot? _buildSnapshot(
    CartState state, {
    String? qrLabel,
    String? qrPayload,
    CustomerDisplayQrPhase qrPhase = CustomerDisplayQrPhase.none,
    String? qrDetail,
    bool clearQr = false,
  }) {
    if (state is! CartLoaded) {
      return const CustomerDisplaySnapshot.idle();
    }
    if (!mounted) return null;

    final ui = context.read<UiBloc>().state;
    final confirming =
        ui is UiLoaded && ui.showConfirmationPanel && state.items.isNotEmpty;
    final processing = context.read<CheckoutBloc>().state is CheckoutProcessing;

    if (state.items.isEmpty) {
      return const CustomerDisplaySnapshot.idle();
    }

    var snap = CustomerDisplaySnapshot.fromCartLoaded(
      state,
      mode: confirming ? CustomerDisplayMode.payment : CustomerDisplayMode.cart,
      adjustedTotal: confirming
          ? CustomerDisplayPaymentTotalsBridge.adjustedTotal
          : null,
      netAdjustment: confirming
          ? CustomerDisplayPaymentTotalsBridge.netAdjustment
          : 0,
      qrLabel: clearQr ? null : qrLabel,
      qrPayload: clearQr ? null : qrPayload,
      qrAmount: clearQr ? null : CustomerDisplayQrBridge.amount,
      qrPhase: clearQr ? CustomerDisplayQrPhase.none : qrPhase,
      qrDetail: clearQr ? null : qrDetail,
      isProcessing: confirming && processing,
    );
    if (clearQr) {
      snap = snap.copyWith(clearQr: true);
    } else if (qrLabel != null ||
        qrPayload != null ||
        qrDetail != null ||
        qrPhase != CustomerDisplayQrPhase.none) {
      snap = snap.copyWith(
        qrLabel: qrLabel,
        qrPayload: qrPayload,
        qrAmount: CustomerDisplayQrBridge.amount,
        qrPhase: qrPhase,
        qrDetail: qrDetail,
      );
    }
    return snap;
  }

  Future<void> _onCheckoutSuccess() async {
    _doneTimer?.cancel();
    _cartIdleTimer?.cancel();
    _lockScreenTimer?.cancel();
    _holdingDone = true;
    _showingLockAd = false;
    _dirty = false;
    CustomerDisplayQrBridge.clear();
    CustomerDisplayPaymentTotalsBridge.clear();
    _pendingQrLabel = null;
    _pendingQrPayload = null;
    _pendingClearQr = false;
    final done = _lastSent.copyWith(
      mode: CustomerDisplayMode.done,
      clearQr: true,
      isProcessing: false,
    );
    _lastSent = done;
    try {
      await _service.sync(done);
    } catch (e, st) {
      AppLogger.error('CustomerDisplayBinder: done sync falló', e, st);
    }
    _doneTimer = Timer(const Duration(seconds: 3), () {
      _holdingDone = false;
      if (!mounted) return;
      _requestSync(immediate: true, clearQr: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CartBloc, CartState>(
          listener: (context, state) => _requestSync(),
        ),
        BlocListener<UiBloc, UiState>(
          listenWhen: (prev, next) {
            final p = prev is UiLoaded && prev.showConfirmationPanel;
            final n = next is UiLoaded && next.showConfirmationPanel;
            return p != n;
          },
          listener: (context, state) {
            final confirming = state is UiLoaded && state.showConfirmationPanel;
            _requestSync(immediate: true, clearQr: !confirming);
          },
        ),
        BlocListener<CheckoutBloc, CheckoutState>(
          listener: (context, state) {
            if (state is CheckoutSuccess) {
              unawaited(_onCheckoutSuccess());
              return;
            }
            _requestSync(immediate: true);
          },
        ),
      ],
      child: widget.child,
    );
  }
}
