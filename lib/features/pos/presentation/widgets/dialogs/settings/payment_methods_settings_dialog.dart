import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_adjustment_display_local_datasource.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_branches_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_event.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_state.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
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
  String? _errorMessage;
  List<Branch> _branches = [];
  List<PaymentMethod> _paymentMethods = [];
  final Map<int, List<int>> _selectedBranches = {};
  final Map<int, int?> _minBranchPriorities = {};
  final Map<int, PaymentAdjustmentDisplayMode> _displayModes = {};
  final Map<int, List<int>> _enabledWeekdays = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final pmBloc = context.read<PaymentMethodsBloc>();
    try {
      final branchesFuture = di.sl<FetchBranchesUsecase>()();
      final configFuture = di.sl<FetchPaymentMethodsConfigUsecase>()();
      final pmFuture = di.sl<FetchPaymentMethodsUsecase>()();
      final prefsFuture =
          di.sl<PaymentAdjustmentDisplayLocalDataSource>().getPrefs();

      final results = await Future.wait([
        branchesFuture,
        configFuture,
        pmFuture,
        prefsFuture,
      ]);
      final branches = results[0] as List<Branch>;
      final config = results[1] as PaymentMethodsConfig;
      final paymentMethods = results[2] as List<PaymentMethod>;
      final savedPrefs =
          results[3] as Map<int, PaymentMethodAdjustmentLocalPrefs>;

      if (pmBloc.state is! PaymentMethodsLoaded) {
        pmBloc.add(LoadPaymentMethods());
      }

      if (!mounted) return;
      setState(() {
        _branches = branches;
        _paymentMethods = paymentMethods;
        for (final item in config.paymentMethodsConfig) {
          _selectedBranches[item.paymentMethodId] =
              List<int>.from(item.branchesSelected);
          _minBranchPriorities[item.paymentMethodId] = item.minBranchPriority;
        }
        for (final pm in paymentMethods) {
          final local = savedPrefs[pm.id];
          _displayModes[pm.id] = local?.displayMode ??
              pm.adjustmentDisplayMode ??
              kDefaultPaymentAdjustmentDisplayMode;
          _enabledWeekdays[pm.id] = List<int>.from(
            local?.enabledWeekdays ??
                pm.discountEnabledWeekdays ??
                kAllWeekdays,
          );
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al cargar los datos: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _onSave() async {
    final list = _paymentMethods.map((pm) {
      return PaymentMethodConfig(
        paymentMethodId: pm.id,
        branchesSelected: _selectedBranches[pm.id] ?? [],
        minBranchPriority: _minBranchPriorities[pm.id],
      );
    }).toList();

    final config = PaymentMethodsConfig(paymentMethodsConfig: list);

    try {
      final prefs = <int, PaymentMethodAdjustmentLocalPrefs>{
        for (final pm in _paymentMethods)
          pm.id: PaymentMethodAdjustmentLocalPrefs(
            displayMode: _displayModes[pm.id] ??
                kDefaultPaymentAdjustmentDisplayMode,
            enabledWeekdays: _enabledWeekdays[pm.id] ?? kAllWeekdays,
          ),
      };
      await di.sl<PaymentAdjustmentDisplayLocalDataSource>().savePrefs(prefs);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error al guardar preferencias de ticket: $e';
      });
      return;
    }

    if (!mounted) return;
    context
        .read<PaymentMethodsBloc>()
        .add(SavePaymentMethodsConfigEvent(config));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PaymentMethodsBloc, PaymentMethodsState>(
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
      builder: (context, state) {
        final isSaving = state is PaymentMethodsSaving;
        final showLoading = _isLoading || state is PaymentMethodsLoading;

        return AlertDialog(
          title: const Text('Configurar Métodos de Pago'),
          content: SizedBox(
            width: AppDimensions.dialogWidth(context, 500),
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
                              'Sucursales, días y cómo mostrar '
                              'descuento/recargo en el ticket, por método.',
                        ),
                        const SizedBox(height: AppDimensions.paddingM),
                        if (_errorMessage != null) ...[
                          SettingsErrorBanner(message: _errorMessage!),
                          const SizedBox(height: AppDimensions.paddingM),
                        ],
                        if (_paymentMethods.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: Text('No hay métodos de pago activos.'),
                            ),
                          )
                        else
                          ..._paymentMethods.map(
                            (pm) => PaymentMethodSettingsCard(
                              paymentMethod: pm,
                              branches: _branches,
                              selectedBranchIds:
                                  _selectedBranches[pm.id] ?? [],
                              enabledWeekdays:
                                  _enabledWeekdays[pm.id] ?? kAllWeekdays,
                              displayMode: _displayModes[pm.id] ??
                                  kDefaultPaymentAdjustmentDisplayMode,
                              enabled: !isSaving,
                              onBranchesChanged: (ids) {
                                setState(() => _selectedBranches[pm.id] = ids);
                              },
                              onWeekdaysChanged: (days) {
                                setState(() => _enabledWeekdays[pm.id] = days);
                              },
                              onDisplayModeChanged: (mode) {
                                setState(() => _displayModes[pm.id] = mode);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: showLoading || isSaving ? null : _onSave,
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
    );
  }
}
