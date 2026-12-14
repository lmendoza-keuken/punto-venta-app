import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_adjustment_display_local_datasource.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_branches_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_event.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_state.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/pdv_config/pdv_config_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/pdv_config/pdv_config_state.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_weekday_rules.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_adjustment_percent_field.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_settings_card.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_info_banner.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

Future<void> showPaymentMethodsSettingsDialog(BuildContext context) async {
  await showDialog<void>(
    barrierDismissible: false,
    context: context,
    builder: (ctx) => const PaymentMethodsSettingsDialog(),
  );
}

class PaymentMethodsSettingsDialog extends StatefulWidget {
  const PaymentMethodsSettingsDialog({super.key});

  @override
  State<PaymentMethodsSettingsDialog> createState() =>
      _PaymentMethodsSettingsDialogState();
}

class _PaymentMethodsSettingsDialogState
    extends State<PaymentMethodsSettingsDialog> {
  bool _isLoading = true;
  bool _configReady = false;
  bool _isRefreshing = false;
  bool _hasEdits = false;
  bool _confirmingDiscard = false;
  String? _errorMessage;
  _PaymentMethodsDraft? _baseline;
  List<Branch> _branches = [];
  List<PaymentMethod> _paymentMethods = [];
  final Map<int, List<int>> _selectedBranches = {};
  final Map<int, int?> _minBranchPriorities = {};
  final Map<int, PaymentAdjustmentDisplayMode> _displayModes = {};
  final Map<int, List<int>> _enabledWeekdays = {};
  final Map<int, TextEditingController> _discountControllers = {};
  final Map<int, PaymentAdjustmentKind> _adjustmentKinds = {};
  final Map<int, QrType?> _qrTypes = {};
  final Map<int, List<PaymentCardTypeAdmin>> _cardTypes = {};
  final Map<int, bool> _enabledFlags = {};

  PaymentAdjustmentDisplayLocalDataSource get _prefsDs =>
      di.sl<PaymentAdjustmentDisplayLocalDataSource>();

  @override
  void initState() {
    super.initState();
    _hydrateFromLoadedPos();
    unawaited(_loadData());
  }

  @override
  void dispose() {
    for (final controller in _discountControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _markEdited() {
    _hasEdits = true;
  }

  List<PaymentMethod> _settingsMethods(List<PaymentMethod> methods) {
    final list = List<PaymentMethod>.from(methods);
    list.sort((a, b) {
      if (a.isDeleted != b.isDeleted) return a.isDeleted ? 1 : -1;
      return 0;
    });
    return list;
  }

  List<Branch> _branchesFromPdvState(PdvConfigState state) {
    if (state is PdvConfigLoaded && state.branches.isNotEmpty) {
      return state.branches;
    }
    if (state is BranchesLoaded && state.branches.isNotEmpty) {
      return state.branches;
    }
    return const [];
  }

  /// Pinta al toque lo que el POS ya tiene en memoria.
  void _hydrateFromLoadedPos() {
    final pmState = context.read<PaymentMethodsBloc>().state;
    final methods = pmState is PaymentMethodsLoaded
        ? _settingsMethods(pmState.paymentMethods)
        : const <PaymentMethod>[];
    final cachedConfig = di.sl<FetchPaymentMethodsConfigUsecase>().cached;
    final branches = _branchesFromPdvState(context.read<PdvConfigBloc>().state);

    if (methods.isEmpty) {
      return;
    }

    _applySnapshot(
      branches: branches,
      paymentMethods: methods,
      config: cachedConfig,
      prefs: const {},
      configReady: cachedConfig != null,
    );
    _isLoading = false;
    _isRefreshing = true;
  }

  void _applySnapshot({
    required List<Branch> branches,
    required List<PaymentMethod> paymentMethods,
    required PaymentMethodsConfig? config,
    required Map<int, PaymentMethodAdjustmentLocalPrefs> prefs,
    required bool configReady,
  }) {
    if (branches.isNotEmpty) {
      _branches = branches;
    }
    if (paymentMethods.isNotEmpty) {
      _paymentMethods = paymentMethods;
    }

    final items = config?.paymentMethodsConfig ?? const <PaymentMethodConfig>[];
    final weekdaysFromConfig = <int, List<int>?>{
      for (final item in items)
        item.paymentMethodId: item.discountEnabledWeekdays,
    };
    final discountFromConfig = <int, double?>{
      for (final item in items) item.paymentMethodId: item.discount,
    };
    final qrFromConfig = <int, QrType?>{
      for (final item in items) item.paymentMethodId: item.qrType,
    };
    final hasQrFromConfig = {for (final item in items) item.paymentMethodId};
    final discountModeFromConfig = <int, PaymentAdjustmentDisplayMode?>{
      for (final item in items) item.paymentMethodId: item.discountMode,
    };
    final enabledFromConfig = <int, bool?>{
      for (final item in items) item.paymentMethodId: item.isEnabled,
    };

    for (final item in items) {
      _selectedBranches[item.paymentMethodId] = List<int>.from(
        item.branchesSelected,
      );
      _minBranchPriorities[item.paymentMethodId] = item.minBranchPriority;
      _cardTypes[item.paymentMethodId] = List<PaymentCardTypeAdmin>.from(
        item.cardTypes,
      );
    }

    for (final pm in _paymentMethods) {
      final local = prefs[pm.id];
      _displayModes[pm.id] =
          discountModeFromConfig[pm.id] ??
          local?.displayMode ??
          pm.adjustmentDisplayMode ??
          kDefaultPaymentAdjustmentDisplayMode;
      _enabledWeekdays[pm.id] = List<int>.from(
        weekdaysFromConfig[pm.id] ??
            pm.discountEnabledWeekdays ??
            local?.enabledWeekdays ??
            kAllWeekdays,
      );
      final signedDiscount = discountFromConfig[pm.id] ?? pm.discount ?? 0;
      _adjustmentKinds[pm.id] = PaymentAdjustmentKindX.fromSigned(
        signedDiscount,
      );
      final formatted = formatAbsolutePercent(signedDiscount);
      final existing = _discountControllers[pm.id];
      if (existing == null) {
        _discountControllers[pm.id] = TextEditingController(text: formatted);
      } else if (!_hasEdits && existing.text != formatted) {
        existing.text = formatted;
      }
      _qrTypes[pm.id] = hasQrFromConfig.contains(pm.id)
          ? (qrFromConfig[pm.id] ?? pm.qrType)
          : pm.qrType;
      _enabledFlags[pm.id] = enabledFromConfig[pm.id] ?? pm.isEnabled;
      _selectedBranches.putIfAbsent(pm.id, () => <int>[]);
      _cardTypes.putIfAbsent(pm.id, () => const <PaymentCardTypeAdmin>[]);
    }

    if (configReady) {
      _configReady = true;
    }
    if (!_hasEdits) {
      _baseline = _captureDraft();
    }
  }

  _PaymentMethodsDraft _captureDraft() {
    return _PaymentMethodsDraft(
      discounts: {
        for (final pm in _paymentMethods)
          pm.id: _discountControllers[pm.id]?.text.trim() ?? '',
      },
      kinds: Map<int, PaymentAdjustmentKind>.from(_adjustmentKinds),
      branches: {
        for (final e in _selectedBranches.entries)
          e.key: List<int>.from(e.value),
      },
      weekdays: {
        for (final e in _enabledWeekdays.entries)
          e.key: List<int>.from(e.value),
      },
      displayModes: Map<int, PaymentAdjustmentDisplayMode>.from(_displayModes),
      cardTypes: {
        for (final e in _cardTypes.entries)
          e.key: List<PaymentCardTypeAdmin>.from(e.value),
      },
      enabledFlags: Map<int, bool>.from(_enabledFlags),
    );
  }

  bool _hasUnsavedChanges() {
    final baseline = _baseline;
    if (baseline == null) return _hasEdits;
    final current = _captureDraft();
    return !baseline.matches(current);
  }

  Future<void> _onCancel() async {
    if (_confirmingDiscard) return;
    final isSaving =
        context.read<PaymentMethodsBloc>().state is PaymentMethodsSaving;
    if (isSaving) return;

    if (!_hasUnsavedChanges()) {
      Navigator.of(context).pop();
      return;
    }

    _confirmingDiscard = true;
    final discard = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cambios sin guardar'),
        content: const Text('Si cancelás, se perderán los cambios realizados.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Seguir editando'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    _confirmingDiscard = false;
    if (discard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _loadData() async {
    final pmBloc = context.read<PaymentMethodsBloc>();
    try {
      final branchesFuture = di.sl<FetchBranchesUsecase>()();
      final configFuture = di.sl<FetchPaymentMethodsConfigUsecase>()();
      final pmFuture = di.sl<FetchPaymentMethodsUsecase>()();
      final prefsFuture = _prefsDs.getPrefs();

      final results = await Future.wait([
        branchesFuture,
        configFuture,
        pmFuture,
        prefsFuture,
      ]);
      final branches = results[0] as List<Branch>;
      final config = results[1] as PaymentMethodsConfig;
      final paymentMethods = _settingsMethods(
        results[2] as List<PaymentMethod>,
      );
      final savedPrefs =
          results[3] as Map<int, PaymentMethodAdjustmentLocalPrefs>;

      if (pmBloc.state is! PaymentMethodsLoaded) {
        pmBloc.add(LoadPaymentMethods());
      }

      if (!mounted) return;
      setState(() {
        if (!_hasEdits) {
          _applySnapshot(
            branches: branches,
            paymentMethods: paymentMethods,
            config: config,
            prefs: savedPrefs,
            configReady: true,
          );
        } else if (branches.isNotEmpty) {
          _branches = branches;
        }
        _isLoading = false;
        _isRefreshing = false;
        _configReady = true;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRefreshing = false;
        if (_paymentMethods.isEmpty) {
          _errorMessage = 'Error al cargar los datos: $e';
          _isLoading = false;
        } else {
          _isLoading = false;
          _configReady = _configReady || _paymentMethods.isNotEmpty;
        }
      });
    }
  }

  Future<void> _onSave() async {
    final discounts = <int, double>{};
    for (final pm in _paymentMethods.where((pm) => !pm.isDeleted)) {
      final parsed = parseAbsolutePercent(
        _discountControllers[pm.id]?.text ?? '',
      );
      if (parsed == null) {
        setState(() {
          _errorMessage = 'Ingresá un % válido para ${pm.shortDescription}';
        });
        return;
      }
      final kind = _adjustmentKinds[pm.id] ?? PaymentAdjustmentKind.discount;
      discounts[pm.id] = kind.applyTo(parsed);
    }

    final list = _paymentMethods.where((pm) => !pm.isDeleted).map((pm) {
      final isCardMethod = pm.showsCardTypesAdmin;
      final cards = isCardMethod
          ? List<PaymentCardTypeAdmin>.from(_cardTypes[pm.id] ?? const [])
          : <PaymentCardTypeAdmin>[];
      final hasInstallments = isCardMethod && adminCardsHaveInstallments(cards);
      return PaymentMethodConfig(
        paymentMethodId: pm.id,
        branchesSelected: _selectedBranches[pm.id] ?? [],
        minBranchPriority: _minBranchPriorities[pm.id],
        discount: discounts[pm.id],
        qrType: _qrTypes[pm.id],
        // Con cuotas, los días viven en cada cuota. El método viaja vacío.
        discountEnabledWeekdays: hasInstallments
            ? <int>[]
            : List<int>.from(_enabledWeekdays[pm.id] ?? kAllWeekdays),
        cardTypes: cards,
        discountMode:
            _displayModes[pm.id] ?? kDefaultPaymentAdjustmentDisplayMode,
        isEnabled: _enabledFlags[pm.id] ?? pm.isEnabled,
      );
    }).toList();

    final config = PaymentMethodsConfig(paymentMethodsConfig: list);

    try {
      // Cache local: espejo del modo ticket y días que también van en el PUT.
      final prefs = <int, PaymentMethodAdjustmentLocalPrefs>{
        for (final pm in _paymentMethods)
          pm.id: PaymentMethodAdjustmentLocalPrefs(
            displayMode:
                _displayModes[pm.id] ?? kDefaultPaymentAdjustmentDisplayMode,
            enabledWeekdays: _enabledWeekdays[pm.id] ?? kAllWeekdays,
          ),
      };
      await _prefsDs.savePrefs(prefs);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error al guardar preferencias de ticket: $e';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _errorMessage = null);
    context.read<PaymentMethodsBloc>().add(
      SavePaymentMethodsConfigEvent(config),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_onCancel());
      },
      child: BlocListener<PaymentMethodsBloc, PaymentMethodsState>(
        listener: (context, state) {
          if (state is PaymentMethodsConfigSaved) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Configuración de métodos de pago guardada'),
                  ],
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
            Navigator.of(context).pop();
          } else if (state is PaymentMethodsError) {
            setState(() {
              _errorMessage = state.message;
            });
          }
        },
        child: BlocBuilder<PaymentMethodsBloc, PaymentMethodsState>(
          buildWhen: (previous, current) {
            final wasSaving = previous is PaymentMethodsSaving;
            final isSaving = current is PaymentMethodsSaving;
            return wasSaving != isSaving ||
                current is PaymentMethodsError ||
                current is PaymentMethodsConfigSaved;
          },
          builder: (context, paymentState) {
            final isSaving = paymentState is PaymentMethodsSaving;
            final showLoading = _isLoading && _paymentMethods.isEmpty;

            return AlertDialog(
              title: const Text('Configurar Métodos de Pago'),
              content: SizedBox(
                width: AppDimensions.dialogWidth(context, 640),
                child: showLoading
                    ? const SizedBox(
                        height: 200,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SettingsInfoBanner(
                              message:
                                  'Sucursales, días, ticket, % y tarjetas '
                                  'con cuotas, por método. Se guardan con Guardar.',
                            ),
                            if (_isRefreshing || !_configReady) ...[
                              const SizedBox(height: 8),
                              const LinearProgressIndicator(minHeight: 2),
                            ],
                            const SizedBox(height: AppDimensions.paddingM),
                            if (_errorMessage != null) ...[
                              SettingsErrorBanner(message: _errorMessage!),
                              const SizedBox(height: AppDimensions.paddingM),
                            ],
                            if (_paymentMethods.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: Text('No hay métodos de pago.'),
                                ),
                              )
                            else
                              ..._paymentMethods.map(
                                (pm) => PaymentMethodSettingsCard(
                                  key: ValueKey(pm.id),
                                  paymentMethod: pm,
                                  branches: _branches,
                                  selectedBranchIds:
                                      _selectedBranches[pm.id] ?? [],
                                  enabledWeekdays:
                                      _enabledWeekdays[pm.id] ?? kAllWeekdays,
                                  displayMode:
                                      _displayModes[pm.id] ??
                                      kDefaultPaymentAdjustmentDisplayMode,
                                  discountController:
                                      _discountControllers[pm.id]!,
                                  adjustmentKind:
                                      _adjustmentKinds[pm.id] ??
                                      PaymentAdjustmentKind.discount,
                                  onAdjustmentKindChanged: (kind) {
                                    _markEdited();
                                    _adjustmentKinds[pm.id] = kind;
                                  },
                                  cardTypes: _cardTypes[pm.id] ?? const [],
                                  onCardTypesChanged: (cards) {
                                    _markEdited();
                                    _cardTypes[pm.id] = cards;
                                  },
                                  isMethodEnabled:
                                      _enabledFlags[pm.id] ?? pm.isEnabled,
                                  onEnabledChanged: (value) {
                                    _markEdited();
                                    setState(() {
                                      _enabledFlags[pm.id] = value;
                                    });
                                  },
                                  enabled: !isSaving,
                                  onBranchesChanged: (ids) {
                                    _markEdited();
                                    _selectedBranches[pm.id] = ids;
                                  },
                                  onWeekdaysChanged: (days) {
                                    _markEdited();
                                    _enabledWeekdays[pm.id] = days;
                                  },
                                  onDisplayModeChanged: (mode) {
                                    _markEdited();
                                    _displayModes[pm.id] = mode;
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : _onCancel,
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: showLoading || isSaving || !_configReady
                      ? null
                      : _onSave,
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PaymentMethodsDraft {
  const _PaymentMethodsDraft({
    required this.discounts,
    required this.kinds,
    required this.branches,
    required this.weekdays,
    required this.displayModes,
    required this.cardTypes,
    required this.enabledFlags,
  });

  final Map<int, String> discounts;
  final Map<int, PaymentAdjustmentKind> kinds;
  final Map<int, List<int>> branches;
  final Map<int, List<int>> weekdays;
  final Map<int, PaymentAdjustmentDisplayMode> displayModes;
  final Map<int, List<PaymentCardTypeAdmin>> cardTypes;
  final Map<int, bool> enabledFlags;

  bool matches(_PaymentMethodsDraft other) {
    final ids = {
      ...discounts.keys,
      ...other.discounts.keys,
      ...kinds.keys,
      ...other.kinds.keys,
      ...branches.keys,
      ...other.branches.keys,
      ...weekdays.keys,
      ...other.weekdays.keys,
      ...displayModes.keys,
      ...other.displayModes.keys,
      ...cardTypes.keys,
      ...other.cardTypes.keys,
      ...enabledFlags.keys,
      ...other.enabledFlags.keys,
    };
    for (final id in ids) {
      if (!_sameDiscount(discounts[id], other.discounts[id])) return false;
      if (kinds[id] != other.kinds[id]) return false;
      if (!_sameInts(branches[id], other.branches[id])) return false;
      if (!_sameInts(weekdays[id], other.weekdays[id])) return false;
      if (displayModes[id] != other.displayModes[id]) return false;
      if (!_sameCards(cardTypes[id], other.cardTypes[id])) return false;
      if ((enabledFlags[id] ?? true) != (other.enabledFlags[id] ?? true)) {
        return false;
      }
    }
    return true;
  }

  static bool _sameDiscount(String? a, String? b) {
    final left = parseAbsolutePercent(a ?? '');
    final right = parseAbsolutePercent(b ?? '');
    if (left != null && right != null) return left == right;
    return (a ?? '').trim() == (b ?? '').trim();
  }

  static bool _sameInts(List<int>? a, List<int>? b) {
    final left = [...(a ?? const <int>[])]..sort();
    final right = [...(b ?? const <int>[])]..sort();
    return listEquals(left, right);
  }

  static bool _sameCards(
    List<PaymentCardTypeAdmin>? a,
    List<PaymentCardTypeAdmin>? b,
  ) {
    final left = a ?? const <PaymentCardTypeAdmin>[];
    final right = b ?? const <PaymentCardTypeAdmin>[];
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (!_sameCard(left[i], right[i])) return false;
    }
    return true;
  }

  static bool _sameCard(PaymentCardTypeAdmin a, PaymentCardTypeAdmin b) {
    if (a.id != b.id ||
        a.paymentMethodId != b.paymentMethodId ||
        a.type != b.type ||
        a.description != b.description) {
      return false;
    }
    if (a.installments.length != b.installments.length) return false;
    for (var i = 0; i < a.installments.length; i++) {
      final left = a.installments[i];
      final right = b.installments[i];
      if (left.id != right.id ||
          left.quantity != right.quantity ||
          left.discount != right.discount ||
          !_sameInts(
            resolvedInstallmentWeekdays(left.discountEnabledWeekdays),
            resolvedInstallmentWeekdays(right.discountEnabledWeekdays),
          )) {
        return false;
      }
    }
    return true;
  }
}
