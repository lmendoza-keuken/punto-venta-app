import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/payment_card_selection_dialogs.dart';

/// Diálogo para seleccionar el método de pago principal (Flujo único)
void showPaymentMethodsSelectorDialog({
  required BuildContext context,
  required List<PaymentMethod> paymentMethods,
  required PaymentMethod? selectedPaymentMethod,
  required IconData Function(String description, String shortDescription)
  getPaymentMethodIcon,
  required Function(PaymentMethod pm) onSelected,
}) {
  showDialog(
    barrierDismissible: false,
    context: context,
    builder: (BuildContext dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.6;
      return AlertDialog(
        title: const Text(
          'Seleccionar Método de Pago',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: double.maxFinite,
            maxHeight: maxHeight,
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: paymentMethods.map((pm) {
                  final isSelected = selectedPaymentMethod?.id == pm.id;
                  final icon = getPaymentMethodIcon(
                    pm.description,
                    pm.shortDescription,
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () async {
                          final resolved =
                              await resolvePaymentMethodCardSelection(
                                context: dialogContext,
                                method: pm,
                              );
                          if (resolved == null || !dialogContext.mounted) {
                            return;
                          }
                          onSelected(resolved);
                          Navigator.of(dialogContext).pop();
                        },
                        borderRadius: BorderRadius.circular(12),
                        mouseCursor: SystemMouseCursors.click,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.grey.shade300,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primary.withValues(
                                          alpha: 0.15,
                                        )
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  icon,
                                  color: isSelected
                                      ? AppColors.primary
                                      : Colors.grey,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pm.description,
                                      style: TextStyle(
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      pm.hasCardTypes
                                          ? '${pm.shortDescription} · elegir tarjeta/cuotas'
                                          : pm.shortDescription,
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle,
                                  color: AppColors.primary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      );
    },
  );
}

bool _isCashPaymentMethod(PaymentMethod pm) {
  return pm.description.toLowerCase().contains('efectivo') ||
      pm.shortDescription.toLowerCase().contains('efectivo');
}

/// "+ Agregar": si no hay Efectivo en la lista, lo agrega directo con el
/// faltante precargado. Si ya está, abre el diálogo para elegir otro.
///
/// Si el único medio aún cubre todo el Total venta, el nuevo queda en 0 y el
/// primero muestra Monto a cobrar = total+%/−%; al bajar ese monto el cubit
/// precarga el faltante en el medio vacío.
void handleAddPaymentMethodPressed({
  required BuildContext context,
  required List<PaymentMethod> allMethods,
  required List<PaymentMethod> selectedPayments,
  required double totalAmount,
  required double totalAllocated,
  required IconData Function(String description, String shortDescription)
  getPaymentMethodIcon,
  required void Function(PaymentMethod pm, double defaultAmount) onMethodAdded,
}) {
  final remaining = ApplyPaymentMethodDiscountUseCase.round2(
    totalAmount - totalAllocated,
  );
  final defaultAmount = remaining > 0 ? remaining : 0.0;

  final hasCash = selectedPayments.any(_isCashPaymentMethod);
  if (!hasCash) {
    PaymentMethod? cash;
    for (final pm in allMethods) {
      if (_isCashPaymentMethod(pm)) {
        cash = pm;
        break;
      }
    }
    if (cash != null) {
      onMethodAdded(cash, defaultAmount);
      return;
    }
  }

  showAddPaymentMethodDialog(
    context: context,
    allMethods: allMethods,
    selectedPayments: selectedPayments,
    totalAmount: totalAmount,
    totalAllocated: totalAllocated,
    getPaymentMethodIcon: getPaymentMethodIcon,
    onMethodAdded: onMethodAdded,
  );
}

/// Diálogo para agregar un nuevo método de pago (Flujo dividido)
void showAddPaymentMethodDialog({
  required BuildContext context,
  required List<PaymentMethod> allMethods,
  required List<PaymentMethod> selectedPayments,
  required double totalAmount,
  required double totalAllocated,
  required IconData Function(String description, String shortDescription)
  getPaymentMethodIcon,
  required Function(PaymentMethod pm, double defaultAmount) onMethodAdded,
}) {
  final selectedIds = selectedPayments.map((pm) => pm.id).toSet();

  final available = allMethods.where((pm) {
    final isCash = _isCashPaymentMethod(pm);
    // Si es efectivo y ya está agregada exactamente esa misma opción (por ID), se filtra
    if (isCash && selectedIds.contains(pm.id)) {
      return false;
    }
    return true;
  }).toList();

  showDialog(
    barrierDismissible: false,
    context: context,
    builder: (BuildContext dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.6;
      return AlertDialog(
        title: const Text(
          'Agregar Método de Pago',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: double.maxFinite,
            maxHeight: maxHeight,
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: available.map((pm) {
                  final icon = getPaymentMethodIcon(
                    pm.description,
                    pm.shortDescription,
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () async {
                          final resolved =
                              await resolvePaymentMethodCardSelection(
                                context: dialogContext,
                                method: pm,
                              );
                          if (resolved == null || !dialogContext.mounted) {
                            return;
                          }
                          final remaining = totalAmount - totalAllocated;
                          final defaultAmount = remaining > 0 ? remaining : 0.0;
                          onMethodAdded(resolved, defaultAmount);
                          Navigator.of(dialogContext).pop();
                        },
                        borderRadius: BorderRadius.circular(12),
                        mouseCursor: SystemMouseCursors.click,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(icon, color: Colors.grey, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pm.description,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.normal,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      pm.shortDescription,
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      );
    },
  );
}

/// Diálogo para cambiar el método en una fila (conserva el monto asignado).
void showChangePaymentMethodDialog({
  required BuildContext context,
  required List<PaymentMethod> allMethods,
  required List<PaymentMethod> selectedPayments,
  required int replaceIndex,
  required IconData Function(String description, String shortDescription)
  getPaymentMethodIcon,
  required void Function(PaymentMethod pm) onMethodSelected,
}) {
  if (replaceIndex < 0 || replaceIndex >= selectedPayments.length) return;

  final current = selectedPayments[replaceIndex];
  final otherCashIds = <int>{};
  for (var i = 0; i < selectedPayments.length; i++) {
    if (i == replaceIndex) continue;
    final pm = selectedPayments[i];
    if (_isCashPaymentMethod(pm)) {
      otherCashIds.add(pm.id);
    }
  }

  final available = allMethods.where((pm) {
    if (_isCashPaymentMethod(pm) && otherCashIds.contains(pm.id)) {
      return false;
    }
    return true;
  }).toList();

  showDialog(
    barrierDismissible: false,
    context: context,
    builder: (BuildContext dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.6;
      return AlertDialog(
        title: const Text(
          'Cambiar Método de Pago',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: double.maxFinite,
            maxHeight: maxHeight,
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: available.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('No hay otros métodos disponibles'),
                  )
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: available.map((pm) {
                        final isCurrent = pm.id == current.id;
                        final icon = getPaymentMethodIcon(
                          pm.description,
                          pm.shortDescription,
                        );

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () async {
                                final resolved =
                                    await resolvePaymentMethodCardSelection(
                                      context: dialogContext,
                                      method: pm,
                                    );
                                if (resolved == null ||
                                    !dialogContext.mounted) {
                                  return;
                                }
                                onMethodSelected(resolved);
                                Navigator.of(dialogContext).pop();
                              },
                              borderRadius: BorderRadius.circular(12),
                              mouseCursor: SystemMouseCursors.click,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isCurrent
                                      ? AppColors.primary.withValues(alpha: 0.1)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isCurrent
                                        ? AppColors.primary
                                        : Colors.grey.shade300,
                                    width: isCurrent ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: isCurrent
                                            ? AppColors.primary.withValues(
                                                alpha: 0.15,
                                              )
                                            : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        icon,
                                        color: isCurrent
                                            ? AppColors.primary
                                            : Colors.grey,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            pm.description,
                                            style: TextStyle(
                                              fontWeight: isCurrent
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            pm.hasCardTypes
                                                ? '${pm.shortDescription} · elegir tarjeta/cuotas'
                                                : pm.shortDescription,
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isCurrent)
                                      const Icon(
                                        Icons.check_circle,
                                        color: AppColors.primary,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      );
    },
  );
}
