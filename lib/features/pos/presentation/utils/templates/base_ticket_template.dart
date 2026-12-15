import 'dart:typed_data';

import 'package:punto_venta_app/core/constants/ticket_template_types.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';
import 'package:punto_venta_app/core/utils/utils.dart' as utils;
import 'package:punto_venta_app/features/pos/domain/entities/cart_log_entry.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/print_job.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/qrcode_image_builder.dart';

/// Clase base
abstract class BaseTicketTemplate {
  static const int lineWidth = 48;

  final PrintJob printJob;

  BaseTicketTemplate({required this.printJob});

  /// Método principal que construye el ticket completo
  Future<List<TicketCommand>> build();

  // === MÉTODOS COMUNES PARA TODOS LOS TEMPLATES ===

  /// Construye el encabezado del ticket
  /// Si isValidInvoice=true e incluye datos fiscales, muestra información fiscal completa
  List<TicketCommand> buildHeader({bool isValidInvoice = false}) {
    final commands = <TicketCommand>[];

    commands.add(TicketCommand.alignment(TicketAlignment.center));

    // Si es factura válida y tenemos datos fiscales, mostrar encabezado fiscal
    if (isValidInvoice && printJob.fiscalIssuerData != null) {
      final fiscalData = printJob.fiscalIssuerData!;

      // Nombre fiscal
      if (fiscalData.fiscalName != null) {
        commands.add(TicketCommand.bold(true));
        commands.add(TicketCommand.text(fiscalData.fiscalName!));
        commands.add(TicketCommand.bold(false));
        commands.add(TicketCommand.feedLine());
      }

      // CUIT
      if (fiscalData.cuit != null) {
        commands.add(TicketCommand.text("C.U.I.T. Nro.: ${fiscalData.cuit!}"));
        commands.add(TicketCommand.feedLine());
      }

      // Ingresos Brutos
      if (fiscalData.iibbCuit != null) {
        commands.add(
          TicketCommand.text("Ing. Brutos: ${fiscalData.iibbCuit!}"),
        );
        commands.add(TicketCommand.feedLine());
      }

      // Dirección
      if (fiscalData.address != null) {
        commands.add(TicketCommand.text("Domicilio: ${fiscalData.address!}"));
        commands.add(TicketCommand.feedLine());
      }

      // Código Postal
      if (fiscalData.postalCode != null) {
        commands.add(TicketCommand.text(fiscalData.postalCode!));
        commands.add(TicketCommand.feedLine());
      }

      // Inicio de actividades
      if (fiscalData.activityStartDate != null) {
        commands.add(
          TicketCommand.text(
            "Inicio de Actividades: ${fiscalData.activityStartDate!}",
          ),
        );
        commands.add(TicketCommand.feedLine());
      }

      // Condición IVA
      if (fiscalData.vatCondition != null) {
        commands.add(TicketCommand.text(fiscalData.vatCondition!));
        commands.add(TicketCommand.feedLine());
      }

      // Documento válido como factura o COPIA
      if (printJob.isCreditNote) {
        // Separador
        commands.add(TicketCommand.feedLine());
        commands.add(TicketCommand.text(buildSeparator('=')));
        commands.add(TicketCommand.feedLine());
        commands.add(TicketCommand.bold(true));

        if (printJob.isCopy) {
          commands.add(TicketCommand.text("COPIA"));
          commands.add(TicketCommand.feedLine());
        }
        commands.add(TicketCommand.text("NOTA DE CREDITO"));
        commands.add(TicketCommand.bold(false));
        commands.add(TicketCommand.feedLine());
        commands.add(TicketCommand.text(buildSeparator('=')));
      } else {
        if (printJob.isCopy) {
          commands.add(TicketCommand.text("COPIA"));
          commands.add(TicketCommand.feedLine());
          commands.add(TicketCommand.text("NO VALIDA COMO FACTURA"));
          commands.add(TicketCommand.bold(false));
          commands.add(TicketCommand.feedLine());
          commands.add(TicketCommand.text(buildSeparator('=')));
        }
        // else {
        //   commands.add(TicketCommand.text("DOCUMENTO VALIDO COMO FACTURA"));
        // }
      }
    } else {
      // Encabezado simple (para templates standard y blackMarket)
      commands.add(TicketCommand.bold(true));
      commands.add(TicketCommand.text("${printJob.enterprise?.name}"));
      commands.add(TicketCommand.bold(false));
      commands.add(TicketCommand.feedLine());

      if (!isValidInvoice) {
        // Para operaciones en negro (blackMarket), mostrar mensaje más prominente
        commands.add(TicketCommand.feedLine());
        commands.add(TicketCommand.text(buildSeparator('=')));
        commands.add(TicketCommand.feedLine());
        commands.add(TicketCommand.bold(true));
        if (printJob.isCreditNote) {
          commands.add(TicketCommand.text("NOTA DE CREDITO"));
        } else {
          commands.add(TicketCommand.text("DOCUMENTO NO VALIDO"));
          commands.add(TicketCommand.feedLine());
          commands.add(TicketCommand.text("COMO FACTURA"));
        }
        commands.add(TicketCommand.bold(false));
        commands.add(TicketCommand.feedLine());
        commands.add(TicketCommand.text(buildSeparator('=')));
      } else {
        // Para factura En blanco sin datos fiscales detallados
        commands.add(TicketCommand.text("Sistema de Punto de Venta"));
        //// COPIA
        if (printJob.isCopy) {
          // Separador
          commands.add(TicketCommand.feedLine());
          commands.add(TicketCommand.text(buildSeparator('=')));
          commands.add(TicketCommand.feedLine());

          // Documento válido como factura o COPIA
          commands.add(TicketCommand.bold(true));
          if (printJob.isCreditNote) {
            commands.add(TicketCommand.text("COPIA"));
            commands.add(TicketCommand.feedLine());
            commands.add(TicketCommand.text("NOTA DE CREDITO"));
          } else {
            commands.add(TicketCommand.text("COPIA"));
            commands.add(TicketCommand.feedLine());
            commands.add(TicketCommand.text("NO VALIDA COMO FACTURA"));
          }
          commands.add(TicketCommand.bold(false));
          commands.add(TicketCommand.feedLine());
          commands.add(TicketCommand.text(buildSeparator('=')));
        }
        commands.add(TicketCommand.feedLine());
        commands.add(
          TicketCommand.text(printJob.isCreditNote ? "Nota de Credito" : ""),
        );
        commands.add(TicketCommand.feedLine());
        commands.add(TicketCommand.feedLine());
        // commands.add(TicketCommand.text(buildSeparator('_')));
      }
    }

    commands.add(TicketCommand.feedLine());
    commands.add(TicketCommand.feedLine());

    return commands;
  }

  /// Construye la información de la orden
  List<TicketCommand> buildOrderInfo() {
    final commands = <TicketCommand>[
      TicketCommand.alignment(TicketAlignment.left),
      TicketCommand.text("${printJob.description}"),
      TicketCommand.feedLine(),
    ];

    // // Mostrar descripción solo para tickets en blanco (whiteMarket)
    // if (printJob.templateType == TicketTemplateType.whiteMarket &&
    //     printJob.description != null &&
    //     printJob.description!.isNotEmpty) {
    //   commands.add(TicketCommand.text(printJob.description!));
    //   commands.add(TicketCommand.feedLine());
    // }

    commands.addAll([
      TicketCommand.lineWithValue(
        "Fecha: ${formatDate(printJob.timestamp)}",
        "Hora: ${formatTime(printJob.timestamp)}",
      ),
      TicketCommand.text("Cajero: ${printJob.cashierName}"),
      TicketCommand.feedLine(),
    ]);

    if (printJob.clientName != null && printJob.clientName!.isNotEmpty) {
      commands.add(TicketCommand.text("Cliente: ${printJob.clientName}"));
      commands.add(TicketCommand.feedLine());

      // Mostrar documento del cliente si está disponible
      if (printJob.client != null) {
        String? documentLabel;
        String? documentValue;

        // Priorizar CUIT, luego DNI, luego document
        if (printJob.client!.cuit != null &&
            printJob.client!.cuit!.isNotEmpty) {
          documentLabel = "CUIT";
          documentValue = printJob.client!.cuit;
        } else if (printJob.client!.dni != null &&
            printJob.client!.dni!.isNotEmpty) {
          documentLabel = "DNI";
          documentValue = printJob.client!.dni;
        } else if (printJob.client!.document != null &&
            printJob.client!.document!.isNotEmpty) {
          documentLabel = "Doc";
          documentValue = printJob.client!.document;
        }

        if (documentLabel != null && documentValue != null) {
          commands.add(TicketCommand.text("$documentLabel: $documentValue"));
          commands.add(TicketCommand.feedLine());
        }
      }
    }

    // commands.add(TicketCommand.text(buildSeparator('_')));
    commands.add(TicketCommand.text(buildSeparator('-')));
    commands.add(TicketCommand.feedLine());
    commands.add(TicketCommand.feedLine());
    commands.add(TicketCommand.feedLine());

    return commands;
  }

  /// Medios del ticket (lista o el único `paymentMethod`).
  List<PaymentMethod> _printPaymentMethods() {
    if (printJob.paymentMethods != null &&
        printJob.paymentMethods!.isNotEmpty) {
      return printJob.paymentMethods!;
    }
    final single = printJob.paymentMethod;
    return single == null ? const [] : [single];
  }

  /// Modo del medio. No usar el modo global del PrintJob: en multi-método
  /// pisaba configs distintas (p. ej. efectivo itemLevel + tarjeta footer).
  PaymentAdjustmentDisplayMode _modeFor(PaymentMethod pm) =>
      pm.adjustmentDisplayMode ?? kDefaultPaymentAdjustmentDisplayMode;

  String _formatAdjustmentPercent(double signedPercent) {
    final abs = signedPercent.abs();
    if (abs == abs.roundToDouble()) return abs.toStringAsFixed(0);
    return abs
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Construye la sección de ítems a partir del log de altas/bajas.
  ///
  /// Cada medio aplica **su** modo a la vez:
  /// - `itemInline` → absorbe su delta en el precio del ítem
  /// - `itemLevel` → línea de desc./recargo debajo del ítem (prorrateo de su delta)
  /// - `footer` → no toca ítems (va al pie / bajo el método)
  List<TicketCommand> buildItemsDetailed({required bool showPricesWithTax}) {
    final commands = <TicketCommand>[
      TicketCommand.alignment(TicketAlignment.left),
    ];
    final entries = _printableLogEntries();
    final methods = _printPaymentMethods();
    final baseTotalForShare = printJob.effectiveBaseTotal;

    var inlineNet = 0.0;
    final itemLevelAdjustments = <({double delta, double percent})>[];
    for (final pm in methods) {
      final delta = ApplyPaymentMethodDiscountUseCase.paymentAdjustmentDelta(
        pm,
      );
      if (delta == 0) continue;
      switch (_modeFor(pm)) {
        case PaymentAdjustmentDisplayMode.itemInline:
          inlineNet += delta;
        case PaymentAdjustmentDisplayMode.itemLevel:
          itemLevelAdjustments.add((
            delta: delta,
            percent: pm.discount ?? 0,
          ));
        case PaymentAdjustmentDisplayMode.footer:
          break;
      }
    }
    inlineNet = ApplyPaymentMethodDiscountUseCase.round2(inlineNet);
    final absorbInPrice = inlineNet != 0 && baseTotalForShare > 0;
    final inlineDiscountPct = absorbInPrice
        ? ApplyPaymentMethodDiscountUseCase.netDiscountPercent(
            baseTotal: baseTotalForShare,
            netAdjustment: inlineNet,
          )
        : 0.0;

    for (final entry in entries) {
      final item = entry.item;
      final isAdd = entry.type == CartActionType.add;
      // se deja en blanco para no mostrar el signo + de la cantidad
      final sign = isAdd ? '' : '-';

      final productName = item.product.name.length > lineWidth - 2
          ? '${item.product.name.substring(0, lineWidth - 5)}...'
          : item.product.name;

      commands.add(TicketCommand.text(productName));
      commands.add(TicketCommand.feedLine());

      final basePrice = item.product.price ?? 0;
      var displayPrice = getDisplayUnitPrice(
        item,
        basePrice,
        showPricesWithTax: showPricesWithTax,
      );
      if (absorbInPrice) {
        displayPrice = ApplyPaymentMethodDiscountUseCase.applyToAmount(
          displayPrice,
          inlineDiscountPct,
        );
      }
      final isWeighted = item.isWeighted == true;
      final lineTotal = isWeighted
          ? displayPrice * (item.weightKg ?? 0.0)
          : displayPrice * item.quantity;
      final totalLabel = '$sign${lineTotal.formatToCurrency()}'.trim();

      final qtyLabel = isWeighted
          ? '$sign${(item.weightKg ?? 0.0).toStringAsFixed(3)} kg'
          : '$sign${item.quantity}';
      // lineWithValue: IP usa 48 cols, PTA0130 reespacia a ~32 (58 mm).
      // Evita pad a 48 que en PTA se parte y deja el total en otra línea.
      final qtyPriceLabel = '  $qtyLabel x ${displayPrice.formatToCurrency()}';
      commands.add(TicketCommand.lineWithValue(qtyPriceLabel, totalLabel));

      if (isAdd &&
          baseTotalForShare > 0 &&
          itemLevelAdjustments.isNotEmpty) {
        final lineBasePrice = getDisplayUnitPrice(
          item,
          basePrice,
          showPricesWithTax: showPricesWithTax,
        );
        final lineBase = isWeighted
            ? lineBasePrice * (item.weightKg ?? 0.0)
            : lineBasePrice * item.quantity;
        for (final adj in itemLevelAdjustments) {
          final lineAdj =
              ApplyPaymentMethodDiscountUseCase.lineAdjustmentAmount(
                lineBase: lineBase,
                baseTotal: baseTotalForShare,
                netAdjustment: adj.delta,
              );
          if (lineAdj <= 0) continue;
          final isSurcharge = adj.delta > 0;
          final pctLabel = _formatAdjustmentPercent(adj.percent);
          commands.add(
            TicketCommand.lineWithValue(
              isSurcharge ? '  Recargo $pctLabel%' : '  Descuento $pctLabel%',
              isSurcharge
                  ? '+${lineAdj.formatToCurrency()}'
                  : '-${lineAdj.formatToCurrency()}',
            ),
          );
        }
      }
    }

    commands.add(TicketCommand.text(buildSeparator('-')));
    commands.add(TicketCommand.feedLine());

    return commands;
  }

  /// Subtotal + líneas de desc./recargo al pie **solo** para medios en `footer`.
  ///
  /// Subtotal = TOTAL − Σ deltas `footer` (= suma visual de ítems con
  /// `itemLevel` / `itemInline` ya aplicados). Así no depende de re-sumar
  /// modos que a veces no viajan en el PrintJob.
  List<TicketCommand> buildPaymentAdjustmentTotalLines() {
    final commands = <TicketCommand>[];
    final footerDeltas = <({String label, double delta})>[];

    for (final pm in _printPaymentMethods()) {
      if (_modeFor(pm) != PaymentAdjustmentDisplayMode.footer) continue;
      final delta = ApplyPaymentMethodDiscountUseCase.paymentAdjustmentDelta(
        pm,
      );
      if (delta == 0) continue;
      final isSurcharge = delta > 0;
      final pctLabel = _formatAdjustmentPercent(pm.discount ?? 0);
      footerDeltas.add((
        label: isSurcharge
            ? 'Recargo ${pm.shortDescription} $pctLabel%:'
            : 'Descuento ${pm.shortDescription} $pctLabel%:',
        delta: delta,
      ));
    }

    if (footerDeltas.isEmpty) return commands;

    final footerNet = ApplyPaymentMethodDiscountUseCase.round2(
      footerDeltas.fold<double>(0, (sum, e) => sum + e.delta),
    );
    // 38.425,05 − 2.403,27 = 36.021,78 (= 19122−1111.11 + 19122−1111.11).
    final itemsSubtotal = ApplyPaymentMethodDiscountUseCase.round2(
      printJob.total - footerNet,
    );

    commands.add(
      TicketCommand.lineWithValue(
        'Subtotal:',
        itemsSubtotal.formatToCurrency(),
      ),
    );

    for (final entry in footerDeltas) {
      final money = entry.delta > 0
          ? '+${entry.delta.abs().formatToCurrency()}'
          : '-${entry.delta.abs().formatToCurrency()}';
      commands.add(TicketCommand.lineWithValue(entry.label, money));
    }

    commands.add(TicketCommand.feedLine());
    return commands;
  }

  List<CartLogEntry> _printableLogEntries() {
    if (printJob.logItems.isNotEmpty) {
      return printJob.logItems;
    }
    return printJob.items
        .map(
          (item) => CartLogEntry(
            id: '',
            type: CartActionType.add,
            item: item,
            timestamp: printJob.timestamp,
          ),
        )
        .toList();
  }

  /// Construye totales con desglose completo de impuestos
  List<TicketCommand> buildDetailedTotals() {
    final commands = <TicketCommand>[];

    // Recargo: impuestos/precios sobre Total a cobrar.
    // Descuento: base de venta + línea "Descuento medios de pago".
    final totalsBase = printJob.hasPaymentSurcharge
        ? printJob.total
        : printJob.effectiveBaseTotal;
    final subtotalAmount =
        (totalsBase -
                printJob.totalTax -
                printJob.iibbTax -
                printJob.vatPerception -
                printJob.internalTax)
            .formatToCurrency();

    if (printJob.showSubtotalAndTax == true) {
      commands.add(TicketCommand.lineWithValue("Subtotal:", subtotalAmount));
    }

    // Percepción IIBB si es mayor a 0
    if (printJob.iibbTax > 0) {
      final iibbAmount = printJob.iibbTax.formatToCurrency();
      final iibbLabel = "Percep. IIBB:";
      commands.add(TicketCommand.lineWithValue(iibbLabel, iibbAmount));
    }

    // Percepción IVA si es mayor a 0
    if (printJob.vatPerception > 0) {
      final vatPercepAmount = printJob.vatPerception.formatToCurrency();
      commands.add(
        TicketCommand.lineWithValue("Percep. IVA:", vatPercepAmount),
      );
    }

    // Impuesto Interno si es mayor a 0
    if (printJob.internalTax > 0) {
      final internalTaxAmount = printJob.internalTax.formatToCurrency();
      final internalTaxLabel = "Imp. Interno:";
      commands.add(
        TicketCommand.lineWithValue(internalTaxLabel, internalTaxAmount),
      );
    }

    // commands.add(TicketCommand.text(buildSeparator('_')));
    commands.add(TicketCommand.feedLine());

    commands.addAll(buildPaymentAdjustmentTotalLines());

    if (printJob.receivedAmount != null && printJob.change != null) {
      final receivedAmount = printJob.receivedAmount!.formatToCurrency();
      final changeAmount = printJob.change!.formatToCurrency();

      commands.add(TicketCommand.feedLine());
      commands.add(TicketCommand.lineWithValue("Recibido:", receivedAmount));
      commands.add(TicketCommand.lineWithValue("Cambio:", changeAmount));
    }

    // Total siempre se muestra
    commands.add(TicketCommand.feedLine());
    commands.add(TicketCommand.bold(true));
    commands.add(TicketCommand.doubleHeight(true));
    commands.add(
      TicketCommand.lineWithValue("TOTAL:", printJob.total.formatToCurrency()),
    );
    commands.add(TicketCommand.doubleHeight(false));
    commands.add(TicketCommand.bold(false));
    // commands.add(TicketCommand.text(buildSeparator('_')));
    commands.add(TicketCommand.feedLine());

    // Siempre mostrar IVA aunque sea 0
    final taxAmount = printJob.totalTax.formatToCurrency();
    commands.add(TicketCommand.feedLine());
    commands.add(
      TicketCommand.text("Regimen de transparencia fiscal al consumidor"),
    );
    commands.add(TicketCommand.feedLine());
    commands.add(TicketCommand.text("(LEY 22743)"));
    commands.add(TicketCommand.feedLine());

    commands.add(TicketCommand.lineWithValue("IVA CONTENIDO:", taxAmount));

    return commands;
  }

  /// Construye totales simplificados sin desglose de impuestos
  List<TicketCommand> buildSimplifiedTotals() {
    final commands = <TicketCommand>[];

    commands.addAll(buildPaymentAdjustmentTotalLines());

    if (printJob.receivedAmount != null && printJob.change != null) {
      final receivedAmount = printJob.receivedAmount!.formatToCurrency();
      final changeAmount = printJob.change!.formatToCurrency();

      commands.add(TicketCommand.lineWithValue("Recibido:", receivedAmount));
      commands.add(TicketCommand.lineWithValue("Cambio:", changeAmount));
      commands.add(TicketCommand.feedLine());
    }

    // Total destacado
    commands.add(TicketCommand.bold(true));
    commands.add(TicketCommand.doubleHeight(true));
    commands.add(
      TicketCommand.lineWithValue("TOTAL:", printJob.total.formatToCurrency()),
    );
    commands.add(TicketCommand.doubleHeight(false));
    commands.add(TicketCommand.bold(false));
    // commands.add(TicketCommand.text(buildSeparator('_')));
    commands.add(TicketCommand.feedLine());

    if (printJob.templateType == TicketTemplateType.whiteMarket) {
      // Siempre mostrar IVA aunque sea 0
      final taxAmount = printJob.totalTax.formatToCurrency();
      commands.add(TicketCommand.feedLine());
      commands.add(
        TicketCommand.text("Regimen de transparencia fiscal al consumidor"),
      );
      commands.add(TicketCommand.feedLine());
      commands.add(TicketCommand.text("(LEY 22743)"));
      commands.add(TicketCommand.feedLine());

      commands.add(TicketCommand.lineWithValue("IVA CONTENIDO:", taxAmount));
    }

    return commands;
  }

  /// Construye la información adicional del ticket
  List<TicketCommand> buildAdditionalInfo() {
    final totalItems = printJob.items.fold(
      0,
      (sum, item) => sum + item.quantity,
    );

    final commands = <TicketCommand>[TicketCommand.feedLine()];

    if (!printJob.isCreditNote) {
      if (printJob.paymentMethods != null &&
          printJob.paymentMethods!.isNotEmpty) {
        commands.add(TicketCommand.text("Metodos de pago:"));
        commands.add(TicketCommand.feedLine());
        for (final pm in printJob.paymentMethods!) {
          final amountStr = (pm.amount ?? 0).formatToCurrency();
          commands.add(TicketCommand.text("  - ${pm.description}: $amountStr"));
          commands.add(TicketCommand.feedLine());
          final cardLine = pm.cardSelectionLabel;
          if (cardLine != null) {
            commands.add(TicketCommand.text("    $cardLine"));
            commands.add(TicketCommand.feedLine());
          }
        }
      } else {
        final pm = printJob.paymentMethod;
        commands.add(
          TicketCommand.text(
            "Metodo de pago: ${pm?.description ?? 'Efectivo'}",
          ),
        );
        commands.add(TicketCommand.feedLine());
        final cardLine = pm?.cardSelectionLabel;
        if (cardLine != null) {
          commands.add(TicketCommand.text("  $cardLine"));
          commands.add(TicketCommand.feedLine());
        }
      }
    }

    commands.addAll([
      TicketCommand.text("Total de articulos: $totalItems"),
      TicketCommand.feedLine(),
      TicketCommand.feedLine(),
    ]);
    return commands;
  }

  /// Construye el código de barras
  List<TicketCommand> buildBarcode() {
    final barcodeValue = printJob.ticketId?.padLeft(8, '0') ?? '00000000';

    return [
      TicketCommand.alignment(TicketAlignment.center),
      TicketCommand.barcode(barcodeValue),
      TicketCommand.feedLine(),
      TicketCommand.feedLine(),
    ];
  }

  /// Construye Imagen de codigo qr
  Future<List<TicketCommand>> buildQrCode() async {
    try {
      final qrUrl = printJob.caeQrCode ?? printJob.cae;

      final List<String> textLines = [];

      if (printJob.cae != null && printJob.cae!.isNotEmpty) {
        textLines.add("CAE: ${printJob.cae}");
      }
      if (printJob.caeDueDate != null && printJob.caeDueDate!.isNotEmpty) {
        textLines.add(
          "Vto. CAE: ${utils.formatDate(printJob.caeDueDate!, fromDateFormat: 'yyyy-MM-dd', toDateFormat: 'dd/MM/yyyy')}",
        );
      }

      if (printJob.templateType == TicketTemplateType.whiteMarket) {
        _addLegendLines(textLines, printJob.fiscalIssuerData?.legend1);
        _addLegendLines(textLines, printJob.fiscalIssuerData?.legend2);
      }

      final qrImageBytes = await QrCodeImageBuilder.buildQrCodeImage(
        qrData: qrUrl ?? '',
        textLines: textLines,
        width: 416,
        qrSize: 250,
      );

      return [
        TicketCommand.alignment(TicketAlignment.center),
        TicketCommand.image(qrImageBytes, 416),
        TicketCommand.feedLine(),
      ];
    } catch (e) {
      print('❌ Error al generar imagen de código QR: $e');
      return [
        TicketCommand.alignment(TicketAlignment.center),
        TicketCommand.text("CAE: ${printJob.cae ?? 'N/A'}"),
        TicketCommand.feedLine(),
        TicketCommand.text("Vto. CAE: ${printJob.caeDueDate ?? 'N/A'}"),
        TicketCommand.feedLine(),
      ];
    }
  }

  /// Construye el pie de página
  List<TicketCommand> buildFooter() {
    return [
      TicketCommand.text("Gracias por su compra!"),
      TicketCommand.feedLine(),
      TicketCommand.feedLine(),
      TicketCommand.feedLine(),
      TicketCommand.cutPaper(),
    ];
  }

  // === UTILIDADES ===

  static void _addLegendLines(List<String> textLines, String? legend) {
    if (legend == null || legend.trim().isEmpty) return;
    for (final line in _wrapLegend(legend.trim(), 28)) {
      textLines.add('$line ');
    }
  }

  static List<String> _wrapLegend(String text, int maxWidth) {
    if (text.length <= maxWidth) return [text];

    final lines = <String>[];
    var currentLine = '';
    for (final word in text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      if (currentLine.isEmpty) {
        currentLine = word;
      } else if ((currentLine.length + 1 + word.length) <= maxWidth) {
        currentLine = '$currentLine $word';
      } else {
        lines.add(currentLine);
        currentLine = word;
      }
    }
    if (currentLine.isNotEmpty) lines.add(currentLine);
    return lines;
  }

  String buildSeparator(String char) {
    return char * lineWidth;
  }

  String formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  String formatTime(DateTime date) {
    return "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}";
  }

  double calculatePriceWithTax(double price, double? taxPercentage) {
    final tax = (taxPercentage ?? 0.0) / 100;
    return price * (1 + tax);
  }

  double getDisplayUnitPrice(
    dynamic item,
    double basePrice, {
    required bool showPricesWithTax,
  }) {
    // si showPricesWithTax es false, mostramos el precio con impuestos
    // si showPricesWithTax es true, mostramos el precio sin impuestos

    if (showPricesWithTax) {
      return basePrice;
    }

    double priceWithTax = calculatePriceWithTax(basePrice, item.product.vat);

    if (item.product.internalTax > 0) {
      final fractional = item.product.fractional ?? 1;
      priceWithTax += item.product.internalTax * fractional;
    }
    return priceWithTax;
  }
}

// === COMANDOS DEL TICKET ===

enum TicketAlignment { left, center, right }

class PrintImageData {
  Uint8List bytes;
  int imageSize;
  PrintImageData(this.bytes, this.imageSize);
}

class TicketCommand {
  factory TicketCommand.textSize({int width = 1, int height = 1}) =>
      TicketCommand._(TicketCommandType.textSize, {
        'width': width,
        'height': height,
      });
  final TicketCommandType type;
  final dynamic value;

  TicketCommand._(this.type, [this.value]);

  factory TicketCommand.image(Uint8List bytes, int imageSize) =>
      TicketCommand._(
        TicketCommandType.image,
        PrintImageData(bytes, imageSize),
      );

  factory TicketCommand.text(String text) =>
      TicketCommand._(TicketCommandType.text, text);
  factory TicketCommand.feedLine() =>
      TicketCommand._(TicketCommandType.feedLine);
  factory TicketCommand.alignment(TicketAlignment align) =>
      TicketCommand._(TicketCommandType.alignment, align);
  factory TicketCommand.bold(bool enable) =>
      TicketCommand._(TicketCommandType.bold, enable);
  factory TicketCommand.doubleHeight(bool enable) =>
      TicketCommand._(TicketCommandType.doubleHeight, enable);
  factory TicketCommand.doubleWidth(bool enable) =>
      TicketCommand._(TicketCommandType.doubleWidth, enable);
  factory TicketCommand.barcode(String code) =>
      TicketCommand._(TicketCommandType.barcode, code);
  factory TicketCommand.barcodeWithType(String code, int barcodeType) =>
      TicketCommand._(TicketCommandType.barcodeWithType, {
        'code': code,
        'type': barcodeType,
      });
  factory TicketCommand.setBarcodeHeight(int height) =>
      TicketCommand._(TicketCommandType.setBarcodeHeight, height);
  factory TicketCommand.setBarcodeWidth(int width) =>
      TicketCommand._(TicketCommandType.setBarcodeWidth, width);
  factory TicketCommand.setBarcodeHRIPosition(int position) =>
      TicketCommand._(TicketCommandType.setBarcodeHRIPosition, position);

  /// [walkLines] solo aplica en PTA (avance Telpo antes de [paperCut]). Default 14 (demo Telpo).
  factory TicketCommand.cutPaper({int walkLines = 14}) =>
      TicketCommand._(TicketCommandType.cutPaper, walkLines);
  factory TicketCommand.lineWithValue(String label, String value) =>
      TicketCommand._(TicketCommandType.lineWithValue, {
        'label': label,
        'value': value,
      });
}

enum TicketCommandType {
  image,
  textSize,
  text,
  feedLine,
  alignment,
  bold,
  doubleHeight,
  doubleWidth,
  barcode,
  barcodeWithType,
  setBarcodeHeight,
  setBarcodeWidth,
  setBarcodeHRIPosition,
  cutPaper,
  lineWithValue,
}
