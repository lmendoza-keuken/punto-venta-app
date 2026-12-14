import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/widgets/responsive_dialog_width.dart';
import 'package:punto_venta_app/features/pos/domain/entities/dispose_reason.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/create_dispose_reason_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/delete_dispose_reason_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_dispose_reasons_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/dispose_reason_list.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_info_banner.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

Future<void> showDisposeReasonSettingsDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const DisposeReasonSettingsDialog(),
  );
}

class DisposeReasonSettingsDialog extends StatefulWidget {
  const DisposeReasonSettingsDialog({super.key});

  @override
  State<DisposeReasonSettingsDialog> createState() =>
      _DisposeReasonSettingsDialogState();
}

class _DisposeReasonSettingsDialogState
    extends State<DisposeReasonSettingsDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _descriptionController = TextEditingController();

  List<DisposeReason> _reasons = [];
  bool _isLoading = true;
  bool _isSaving = false;
  int? _deletingId;
  String? _errorMessage;
  bool _showCreateForm = false;

  FetchDisposeReasonsUsecase get _fetchReasons =>
      di.sl<FetchDisposeReasonsUsecase>();

  @override
  void initState() {
    super.initState();
    final cached = _fetchReasons.cached;
    if (cached != null) {
      _reasons = List<DisposeReason>.from(cached);
      _isLoading = false;
      _showCreateForm = cached.isEmpty;
    }
    _loadReasons();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.grey.shade50,
      counterText: '',
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Future<void> _loadReasons() async {
    if (_reasons.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else {
      _errorMessage = null;
    }

    try {
      final reasons = await _fetchReasons();
      if (!mounted) return;
      setState(() {
        _reasons = reasons;
        _isLoading = false;
        if (reasons.isEmpty) _showCreateForm = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final created = await di.sl<CreateDisposeReasonUsecase>()(
        code: _codeController.text.trim().toUpperCase(),
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      _codeController.clear();
      _descriptionController.clear();
      setState(() {
        _reasons = [..._reasons, created];
        _isSaving = false;
        _showCreateForm = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _confirmDelete(DisposeReason reason) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar motivo'),
        content: Text(
          'Se va a eliminar "${reason.description}"'
          '${reason.code != null ? ' (${reason.code})' : ''}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _delete(reason.id);
  }

  Future<void> _delete(int reasonId) async {
    setState(() {
      _deletingId = reasonId;
      _errorMessage = null;
    });

    try {
      await di.sl<DeleteDisposeReasonUsecase>()(reasonId);
      if (!mounted) return;
      setState(() {
        _reasons = _reasons.where((r) => r.id != reasonId).toList();
        _deletingId = null;
        if (_reasons.isEmpty) _showCreateForm = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _deletingId = null;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _buildCreateForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _codeController,
            enabled: !_isSaving,
            textCapitalization: TextCapitalization.characters,
            maxLength: 3,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
              LengthLimitingTextInputFormatter(3),
              TextInputFormatter.withFunction((oldValue, newValue) {
                return newValue.copyWith(text: newValue.text.toUpperCase());
              }),
            ],
            decoration: _fieldDecoration(label: 'Código', hint: 'Ej: VEN'),
            validator: (value) {
              final code = value?.trim() ?? '';
              if (code.isEmpty) return 'Código requerido';
              if (code.length > 3) return 'Máximo 3 caracteres';
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            enabled: !_isSaving,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
            decoration: _fieldDecoration(
              label: 'Descripción',
              hint: 'Ej: Mercadería vencida',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Descripción requerida';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_reasons.isNotEmpty)
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () => setState(() => _showCreateForm = false),
                  child: const Text('Cancelar'),
                ),
              const Spacer(),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Guardar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReasonsList() {
    if (_reasons.isEmpty) {
      return const DisposeReasonsEmptyState();
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 320),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _reasons.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final reason = _reasons[index];
          return DisposeReasonTile(
            reason: reason,
            deleting: _deletingId == reason.id,
            enabled: _deletingId == null && !_isSaving,
            onDelete: () => _confirmDelete(reason),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isSaving || _deletingId != null;

    return AlertDialog(
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.delete_forever_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Text('Motivos de mal estado')),
        ],
      ),
      content: ResponsiveDialogWidth(
        preferredWidth: 460,
        child: _isLoading
            ? const SizedBox(
                height: 140,
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SettingsInfoBanner(
                      message:
                          'Se usan al descartar mercadería en mal estado. '
                          'El código queda asociado al movimiento.',
                    ),
                    const SizedBox(height: 14),
                    if (!_showCreateForm) ...[
                      Text(
                        _reasons.length == 1
                            ? '1 motivo'
                            : '${_reasons.length} motivos',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildReasonsList(),
                      const SizedBox(height: 12),
                      DisposeReasonAddButton(
                        onPressed: busy
                            ? null
                            : () => setState(() => _showCreateForm = true),
                      ),
                    ] else ...[
                      Text(
                        _reasons.isEmpty
                            ? 'Alta del primer motivo'
                            : 'Nuevo motivo',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildCreateForm(),
                    ],
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      SettingsErrorBanner(message: _errorMessage!),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
