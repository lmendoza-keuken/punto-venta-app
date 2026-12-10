import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/domain/entities/client.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/pdv_config_repository.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_branches_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_pdv_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_vat_categories_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/clients/clients_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/clients/clients_event.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/clients/clients_state.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/pdv_config/pdv_config_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/pdv_config/pdv_config_event.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/pdv_config/pdv_config_state.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

import 'widgets/pdv_client_selector.dart';
import 'widgets/pdv_selected_client_status.dart';

Future<({int pdvId, int sucursalId})?> showPdvSettingsDialog(
  BuildContext context,
  bool isAdmin,
) async {
  return await showDialog<({int pdvId, int sucursalId})>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => BlocProvider(
      create: (_) => PdvConfigBloc(
        fetchPdvConfigUsecase: di.sl<FetchPdvConfigUsecase>(),
        fetchBranchesUsecase: di.sl<FetchBranchesUsecase>(),
        getVatCategoriesUsecase: di.sl<GetVatCategoriesUsecase>(),
        repository: di.sl<PdvConfigRepository>(),
      )..add(FetchPdvConfigEvent()),
      child: _PdvSettingsDialogContent(isAdmin),
    ),
  );
}

class _PdvSettingsDialogContent extends StatefulWidget {
  final bool isAdmin;
  const _PdvSettingsDialogContent(this.isAdmin);

  @override
  State<_PdvSettingsDialogContent> createState() =>
      _PdvSettingsDialogContentState();
}

class _PdvSettingsDialogContentState extends State<_PdvSettingsDialogContent> {
  final formKey = GlobalKey<FormState>();
  final TextEditingController _clientSearchController = TextEditingController();
  final TextEditingController _daysLimitController = TextEditingController();
  final TextEditingController _checkUpdatePeriodController =
      TextEditingController();
  Timer? _searchDebounce;

  List<Branch> _branches = [];
  Branch? _selectedBranch;
  Branch? _selectedNonDefaultClientBranch;

  List<Client> _clients = [];
  bool _isClientsLoading = true;
  Client? _selectedClient;
  String _clientSearchQuery = '';
  String? _localError;
  PdvConfig? _pdvConfig;
  int? _creditNoteDaysLimit;
  int? _checkUpdatePeriod;
  bool _showTotalSaleToCashier = false;
  bool _autoCameraBarcodeScan = false;
  PaymentAdjustmentDisplayMode _paymentAdjustmentDisplayMode =
      kDefaultPaymentAdjustmentDisplayMode;

  @override
  void initState() {
    super.initState();

    final clientsState = context.read<ClientsBloc>().state;
    if (clientsState is ClientsLoaded) {
      _clients = clientsState.clients;
      _isClientsLoading = false;
    }
    context.read<ClientsBloc>().add(LoadClients());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _clientSearchController.dispose();
    _daysLimitController.dispose();
    _checkUpdatePeriodController.dispose();
    super.dispose();
  }

  void _onClientsState(ClientsState state) {
    if (state is ClientsLoaded) {
      setState(() {
        _clients = state.clients;
        _isClientsLoading = false;
        _syncSelectedClientFromConfig();
      });
    } else if (state is ClientsLoading) {
      if (_clients.isEmpty) {
        setState(() => _isClientsLoading = true);
      }
    } else if (state is ClientsError) {
      setState(() => _isClientsLoading = false);
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _clientSearchQuery = value.toLowerCase());
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _clientSearchController.clear();
    setState(() => _clientSearchQuery = '');
  }

  void _updateControllersFromConfig(PdvConfig config, List<Branch> branches) {
    _branches = branches;
    _pdvConfig = config;

    if (config.branchId != null && branches.isNotEmpty) {
      _selectedBranch = branches.firstWhere(
        (b) => b.id == config.branchId,
        orElse: () => branches.first,
      );
    }

    if (config.nonDefaultClientBranchId != null && branches.isNotEmpty) {
      _selectedNonDefaultClientBranch = branches.firstWhere(
        (b) => b.id == config.nonDefaultClientBranchId,
        orElse: () => branches.first,
      );
    } else {
      _selectedNonDefaultClientBranch = _selectedBranch;
    }

    _creditNoteDaysLimit = config.creditNoteDaysLimit;
    _daysLimitController.text = config.creditNoteDaysLimit?.toString() ?? '';
    _checkUpdatePeriod = config.checkUpdatePeriod;
    _checkUpdatePeriodController.text =
        config.checkUpdatePeriod?.toString() ?? '';
    _showTotalSaleToCashier = config.showTotalSaleToCashier ?? false;
    _autoCameraBarcodeScan = config.autoCameraBarcodeScan ?? false;
    _paymentAdjustmentDisplayMode = PaymentAdjustmentDisplayModeX.fromStorage(
      config.paymentAdjustmentDisplayMode,
      fallback: kDefaultPaymentAdjustmentDisplayMode,
    );

    _syncSelectedClientFromConfig();
  }

  void _syncSelectedClientFromConfig() {
    if (_pdvConfig?.pdvId == null || _clients.isEmpty) return;
    final matched = _clients.where((c) => c.id == _pdvConfig!.pdvId).toList();
    if (matched.isNotEmpty) {
      _selectedClient = matched.first;
    }
  }

  void _onBranchSelected(Branch? branch) {
    setState(() {
      _selectedBranch = branch;
    });
  }

  void _onNonDefaultClientBranchSelected(Branch? branch) {
    setState(() {
      _selectedNonDefaultClientBranch = branch;
    });
  }

  void _onClientSelected(Client? client) {
    setState(() {
      _selectedClient = client;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ClientsBloc, ClientsState>(
      listener: (context, state) => _onClientsState(state),
      child: BlocConsumer<PdvConfigBloc, PdvConfigState>(
        listener: (context, state) {
          if (state is PdvConfigLoaded) {
            setState(() {
              _updateControllersFromConfig(state.config, state.branches);
            });
          } else if (state is PdvConfigSaved) {
            context.read<ClientsBloc>().add(LoadDefaultClientEvent());
            Navigator.of(context).pop((
              pdvId: state.config.pdvId,
              sucursalId: state.config.branchId,
            ));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Configuración del PDV guardada'),
                  ],
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else if (state is PdvConfigError) {
            setState(() => _localError = null);
          }
        },
        builder: (context, state) {
          final isConfigLoading =
              state is PdvConfigLoading || state is BranchesLoading;
          final canSave = !isConfigLoading && !_isClientsLoading;

          return AlertDialog(
            title: const Text('Configuración del PDV'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: SizedBox(
                  width: AppDimensions.dialogWidth(context, 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Builder(
                        builder: (context) {
                          final String message;
                          final Color bgColor;
                          final Color borderColor;
                          final IconData icon;
                          final Color accentColor;

                          if (state is PdvConfigError || _localError != null) {
                            message = (state is PdvConfigError)
                                ? state.message
                                : _localError!;
                            bgColor = Colors.red.shade50;
                            borderColor = Colors.red.shade200;
                            icon = Icons.error_outline;
                            accentColor = Colors.red;
                          } else {
                            message = isConfigLoading
                                ? 'Cargando configuración...'
                                : 'Configura los datos de tu punto de venta';
                            bgColor = AppColors.primary.withValues(alpha: 0.1);
                            borderColor = AppColors.primary.withValues(
                              alpha: 0.2,
                            );
                            icon = Icons.info_outline;
                            accentColor = AppColors.primary;
                          }

                          return Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: borderColor),
                            ),
                            child: Row(
                              children: [
                                Icon(icon, size: 20, color: accentColor),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    message,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: accentColor.withValues(alpha: 0.9),
                                      fontWeight:
                                          (state is PdvConfigError ||
                                              _localError != null)
                                          ? FontWeight.w500
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppDimensions.paddingM),
                      if (isConfigLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else ...[
                        _PdvExpandableSection(
                          title: 'Sucursales',
                          icon: Icons.business,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: DropdownButtonFormField<Branch>(
                                initialValue: _selectedBranch,
                                decoration: const InputDecoration(
                                  labelText: 'Seleccionar Sucursal',
                                  prefixIcon: Icon(
                                    Icons.business,
                                    color: AppColors.primary,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                                items: _branches.map((branch) {
                                  return DropdownMenuItem<Branch>(
                                    value: branch,
                                    child: Text(
                                      '${branch.name} - Id: ${branch.id}',
                                    ),
                                  );
                                }).toList(),
                                onChanged: _onBranchSelected,
                                validator: (v) {
                                  if (v == null) {
                                    return 'Selecciona una sucursal';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(height: AppDimensions.paddingM),
                            DropdownButtonFormField<Branch>(
                              initialValue: _selectedNonDefaultClientBranch,
                              decoration: const InputDecoration(
                                labelText: 'Sucursal (otros clientes)',
                                prefixIcon: Icon(
                                  Icons.storefront_outlined,
                                  color: AppColors.primary,
                                ),
                                border: OutlineInputBorder(),
                                helperText: 'Sucursal fija cuando se factura a un cliente distinto al default',
                              ),
                              items: _branches.map((branch) {
                                return DropdownMenuItem<Branch>(
                                  value: branch,
                                  child: Text(
                                    '${branch.name} - Id: ${branch.id}',
                                  ),
                                );
                              }).toList(),
                              onChanged: _onNonDefaultClientBranchSelected,
                              validator: (v) {
                                if (v == null) {
                                  return 'Selecciona una sucursal para otros clientes';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                        _PdvExpandableSection(
                          title: 'Notas de crédito',
                          icon: Icons.receipt_long_outlined,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: TextFormField(
                                controller: _daysLimitController,
                                decoration: const InputDecoration(
                                  labelText: 'Días límite para anulación',
                                  hintText: 'Ej. 30',
                                  prefixIcon: Icon(
                                    Icons.calendar_today,
                                    color: AppColors.primary,
                                  ),
                                  border: OutlineInputBorder(),
                                  helperText: 'Cantidad de días hacia atrás permitidos para anular',
                                ),
                                keyboardType: TextInputType.number,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return null;
                                  }
                                  final parsed = int.tryParse(v);
                                  if (parsed == null || parsed < 0) {
                                    return 'Ingresa un número entero positivo';
                                  }
                                  return null;
                                },
                                onChanged: (v) {
                                  _creditNoteDaysLimit = int.tryParse(v);
                                },
                              ),
                            ),
                          ],
                        ),
                        _PdvExpandableSection(
                          title: 'Cliente default',
                          icon: Icons.person_outline,
                          children: [
                            PdvSelectedClientStatus(
                              selectedClient: _selectedClient,
                              isAdmin: widget.isAdmin,
                            ),
                            if (widget.isAdmin) ...[
                              const SizedBox(height: AppDimensions.paddingM),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _clientSearchController,
                                builder: (context, value, _) {
                                  return TextFormField(
                                    controller: _clientSearchController,
                                    decoration: InputDecoration(
                                      labelText: 'Buscar cliente',
                                      hintText: 'Nombre, ID o documento',
                                      prefixIcon: const Icon(
                                        Icons.search,
                                        color: AppColors.primary,
                                      ),
                                      border: const OutlineInputBorder(),
                                      suffixIcon: value.text.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(Icons.clear),
                                              onPressed: _clearSearch,
                                            )
                                          : null,
                                    ),
                                    onChanged: _onSearchChanged,
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              PdvClientSelector(
                                clients: _clients,
                                isLoading: _isClientsLoading,
                                selectedClient: _selectedClient,
                                searchQuery: _clientSearchQuery,
                                onClientSelected: _onClientSelected,
                              ),
                            ],
                          ],
                        ),
                        if (widget.isAdmin) ...[
                          _PdvExpandableSection(
                            title: 'Actualizaciones',
                            icon: Icons.system_update,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: TextFormField(
                                  controller: _checkUpdatePeriodController,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Comprobantes para verificar update',
                                    hintText: 'Ej. 50',
                                    prefixIcon: Icon(
                                      Icons.system_update,
                                      color: AppColors.primary,
                                    ),
                                    border: OutlineInputBorder(),
                                    helperText: 'Cantidad de comprobantes emitidos antes de verificar una actualización',
                                  ),
                                  keyboardType: TextInputType.number,
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return null;
                                    }
                                    final parsed = int.tryParse(v);
                                    if (parsed == null || parsed < 0) {
                                      return 'Ingresa un número entero positivo';
                                    }
                                    return null;
                                  },
                                  onChanged: (v) {
                                    _checkUpdatePeriod = int.tryParse(v);
                                  },
                                ),
                              ),
                            ],
                          ),
                          _PdvExpandableSection(
                            title: 'Reportes',
                            icon: Icons.bar_chart_outlined,
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Mostrar total de venta al cajero',
                                ),
                                subtitle: const Text(
                                  'Sin esto, VEN/CAJ ven tickets pero no los totales del resumen',
                                ),
                                value: _showTotalSaleToCashier,
                                onChanged: (value) {
                                  setState(() {
                                    _showTotalSaleToCashier = value;
                                  });
                                },
                              ),
                            ],
                          ),
                          _PdvExpandableSection(
                            title: 'Aplicacion / Modo Escaneo',
                            icon: Icons.receipt_long,
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Escaneo automático con cámara',
                                ),
                                subtitle: const Text(
                                  'En el POS (modo código de barras), la cámara detecta códigos sin abrir la vista de escáner',
                                ),
                                value: _autoCameraBarcodeScan,
                                onChanged: (value) {
                                  setState(() {
                                    _autoCameraBarcodeScan = value;
                                  });
                                },
                              ),
                            ],
                          ),

                          _PdvExpandableSection(
                            title: 'Ticket / medios de pago',
                            icon: Icons.receipt_long,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child:
                                    DropdownButtonFormField<
                                      PaymentAdjustmentDisplayMode
                                    >(
                                      initialValue:
                                          _paymentAdjustmentDisplayMode,
                                      decoration: const InputDecoration(
                                        labelText:
                                            'Descuento / recargo en el ticket',
                                        prefixIcon: Icon(Icons.receipt_long, color: AppColors.primary,),
                                        border: OutlineInputBorder(),
                                        helperText: 'Aplica igual a descuento y a recargo de medios de pago',
                                      ),
                                      items: PaymentAdjustmentDisplayMode.values
                                          .map(
                                            (mode) => DropdownMenuItem(
                                              value: mode,
                                              child: Text(mode.label),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        if (value == null) return;
                                        setState(() {
                                          _paymentAdjustmentDisplayMode = value;
                                        });
                                      },
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(null),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: canSave
                    ? () {
                        if (!formKey.currentState!.validate()) return;

                        if (_selectedClient == null) {
                          setState(() {
                            _localError =
                                'Debes seleccionar un cliente default';
                          });
                          return;
                        }

                        setState(() => _localError = null);

                        final pdvId = _selectedClient!.id;
                        final branchId = _selectedBranch!.id;
                        final nonDefaultClientBranchId =
                            _selectedNonDefaultClientBranch!.id;

                        final newConfig = (_pdvConfig ?? const PdvConfig())
                            .copyWith(
                              pdvId: pdvId,
                              branchId: branchId,
                              nonDefaultClientBranchId:
                                  nonDefaultClientBranchId,
                              branchNumber: _pdvConfig?.branchNumber ?? '',
                              creditNoteDaysLimit: _creditNoteDaysLimit,
                              checkUpdatePeriod:
                                  _checkUpdatePeriod ??
                                  _pdvConfig?.checkUpdatePeriod,
                              showTotalSaleToCashier: _showTotalSaleToCashier,
                              autoCameraBarcodeScan: _autoCameraBarcodeScan,
                              paymentAdjustmentDisplayMode:
                                  _paymentAdjustmentDisplayMode.storageValue,
                            );

                        context.read<PdvConfigBloc>().add(
                          SavePdvConfigEvent(newConfig),
                        );
                      }
                    : null,
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PdvExpandableSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  final bool initiallyExpanded;

  const _PdvExpandableSection({
    required this.title,
    required this.icon,
    required this.children,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          maintainState: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Icon(icon, color: AppColors.primary, size: 22),
          title: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          children: children,
        ),
      ),
    );
  }
}
