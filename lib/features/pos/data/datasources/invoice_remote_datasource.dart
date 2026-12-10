import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:retrofit/retrofit.dart';
import 'package:punto_venta_app/core/config/api_config.dart';
import 'package:punto_venta_app/core/network/base_url_failover.dart';
import 'package:punto_venta_app/core/network/error_handler.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/core/utils/confirm_sale_flow_logger.dart';
import 'package:punto_venta_app/features/pos/data/models/invoice_payload_model.dart';
import 'package:punto_venta_app/features/pos/data/models/invoice_response_model.dart';
import 'package:punto_venta_app/features/pos/domain/entities/print_job.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/tax_repository.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

part 'invoice_remote_datasource.g.dart';

@RestApi()
abstract class InvoiceService {
  factory InvoiceService(Dio dio, {String baseUrl}) = _InvoiceService;

  @POST('tickets/')
  Future<dynamic> sendInvoice(@Body() Map<String, dynamic> body);
}

abstract class InvoiceRemoteDataSource {
  Future<InvoiceResponseModel> sendInvoice(PrintJob job);
}

class InvoiceRemoteDataSourceImpl implements InvoiceRemoteDataSource {
  InvoiceService get _apiService => di.sl<InvoiceService>();
  final TaxRepository taxRepository;

  InvoiceRemoteDataSourceImpl({
    required this.taxRepository,
  });

  @override
  Future<InvoiceResponseModel> sendInvoice(PrintJob job) async {
    ConfirmSaleFlowLog.step('invoice_ds_start');
    ConfirmSaleFlowLog.step('load_taxes_for_payload_from_cache');
    final taxes = await taxRepository.getCachedTaxes();
    ConfirmSaleFlowLog.step(
      'taxes_cache_ready',
      detail: 'count=${taxes.length} source=local_cache',
    );
    if (taxes.isEmpty) {
      AppLogger.warn(
        'ConfirmSale: cache de taxes vacío — payload usará IDs por porcentaje',
      );
    }

    ConfirmSaleFlowLog.step(
      'map_invoice_payload_start',
      detail:
          'ticketId=${job.ticketId} items=${job.logItems.length} '
          'total=${job.total}',
    );
    final mapSw = Stopwatch()..start();
    final payload = InvoicePayload.fromPrintJob(job, taxes).toJson();
    mapSw.stop();
    ConfirmSaleFlowLog.step(
      'map_invoice_payload_done',
      detail:
          'mapElapsedMs=${mapSw.elapsedMilliseconds} '
          'payloadKeys=${payload.keys.join(",")} '
          'paymentMethods=${(payload['paymentMethods'] as List?)?.length ?? 0} '
          'items=${(payload['items'] as List?)?.length ?? 0}',
    );

    // Dump local del body enviado a POST tickets/ para revisión.
    await _dumpTicketPayload(payload, ticketId: job.ticketId);

    final urlAtStart = ApiConfig.activeBaseUrl;
    final endpoint = ApiConfig.invoiceUrl;
    final sw = Stopwatch()..start();

    AppLogger.info(
      'ConfirmSale: request start '
      'method=POST path=/tickets/ '
      'baseUrl=$urlAtStart '
      'url=$endpoint '
      'ticketId=${job.ticketId} '
      'total=${job.total} '
      'failoverCandidates=${ApiConfig.baseUrls.length}',
    );
    ConfirmSaleFlowLog.step(
      'http_request_start',
      detail: 'url=$endpoint baseUrl=$urlAtStart',
    );

    try {
      final response = await BaseUrlFailover.runWithFailover(() async {
        final attemptUrl = ApiConfig.activeBaseUrl;
        final attemptSw = Stopwatch()..start();
        AppLogger.info(
          'ConfirmSale: HTTP attempt start baseUrl=$attemptUrl url=$attemptUrl/tickets/',
        );
        try {
          final Map<String, dynamic> data =
              await _apiService.sendInvoice(payload);
          attemptSw.stop();
          AppLogger.info(
            'ConfirmSale: HTTP attempt ok '
            'baseUrl=$attemptUrl '
            'elapsedMs=${attemptSw.elapsedMilliseconds}',
          );
          return InvoiceResponseModel.fromJson(data,
              defaultTicketId: job.ticketId);
        } catch (e) {
          attemptSw.stop();
          AppLogger.warn(
            'ConfirmSale: HTTP attempt fail '
            'baseUrl=$attemptUrl '
            'elapsedMs=${attemptSw.elapsedMilliseconds} '
            'error=$e',
          );
          rethrow;
        }
      });

      sw.stop();
      final urlAtEnd = ApiConfig.activeBaseUrl;
      final urlChanged = urlAtStart != urlAtEnd;
      AppLogger.info(
        'ConfirmSale: response ok '
        'elapsedMs=${sw.elapsedMilliseconds} '
        'baseUrlStart=$urlAtStart '
        'baseUrlEnd=$urlAtEnd '
        'urlChanged=$urlChanged '
        'ticketId=${response.ticketId}',
      );
      ConfirmSaleFlowLog.step(
        'http_request_done',
        detail:
            'requestElapsedMs=${sw.elapsedMilliseconds} '
            'urlChanged=$urlChanged '
            'baseUrlEnd=$urlAtEnd '
            'ticketId=${response.ticketId}',
      );
      return response;
    } catch (e) {
      sw.stop();
      final urlAtEnd = ApiConfig.activeBaseUrl;
      final urlChanged = urlAtStart != urlAtEnd;
      AppLogger.error(
        'ConfirmSale: response error '
        'elapsedMs=${sw.elapsedMilliseconds} '
        'baseUrlStart=$urlAtStart '
        'baseUrlEnd=$urlAtEnd '
        'urlChanged=$urlChanged',
        e,
      );
      ConfirmSaleFlowLog.step(
        'http_request_error',
        detail:
            'requestElapsedMs=${sw.elapsedMilliseconds} '
            'urlChanged=$urlChanged',
      );
      throw Exception(ErrorHandler.handleError(e,
          defaultMessage: 'Error al enviar factura'));
    }
  }

  /// Guarda el JSON del payload para revisión en **todos** los dirs escribibles.
  ///
  /// Android (Device File Explorer):
  /// `Android/data/<package>/files/ticket_payloads/`
  /// Desktop: `ticket_payloads/` bajo el cwd del proceso si escribible.
  Future<void> _dumpTicketPayload(
    Map<String, dynamic> payload, {
    String? ticketId,
  }) async {
    try {
      final dirs = await _resolveTicketPayloadDirs();
      if (dirs.isEmpty) {
        throw StateError('Sin directorios escribibles para ticket_payloads');
      }
      final safeId =
          (ticketId ?? 'unknown').replaceAll(RegExp(r'[^\w\-.]'), '_');
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final fileName = 'ticket_${safeId}_$stamp.json';
      final body = const JsonEncoder.withIndent('  ').convert(payload);
      final saved = <String>[];

      for (final dir in dirs) {
        try {
          final file = File(
            '${dir.path}${Platform.pathSeparator}$fileName',
          );
          await file.writeAsString(body, flush: true);
          saved.add(file.path);
        } catch (e) {
          AppLogger.warn(
            'ConfirmSale: dump parcial falló en ${dir.path}: $e',
          );
        }
      }

      if (saved.isEmpty) {
        throw StateError('No se pudo escribir en ningún ticket_payloads');
      }

      final payments = payload['paymentMethods'];
      AppLogger.info(
        'ConfirmSale: ticket payload dump ok '
        'paths=${saved.join(' | ')} '
        'total=${payload['total']} '
        'paymentMethods=$payments',
      );
      ConfirmSaleFlowLog.step(
        'ticket_payload_dump',
        detail: 'paths=${saved.join(' | ')}',
      );
    } catch (e) {
      AppLogger.warn(
        'ConfirmSale: no se pudo guardar dump JSON del ticket: $e',
      );
    }
  }

  Future<List<Directory>> _resolveTicketPayloadDirs() async {
    final sep = Platform.pathSeparator;
    final candidates = <Directory>[];
    final errors = <String>[];

    Future<void> addPath(
      String label,
      Future<Directory?> Function() getBase,
    ) async {
      try {
        final base = await getBase();
        if (base == null) return;
        final path = base.path;
        if (path.isEmpty || path == '/' || path == sep) return;
        candidates.add(Directory('$path${sep}ticket_payloads'));
      } catch (e) {
        errors.add('$label: $e');
      }
    }

    // Android: external primero (visible en Device File Explorer → files/).
    if (Platform.isAndroid) {
      await addPath('external', () async => getExternalStorageDirectory());
    }
    await addPath('documents', () async => getApplicationDocumentsDirectory());
    await addPath('support', () async => getApplicationSupportDirectory());
    await addPath('temporary', () async => getTemporaryDirectory());

    // Desktop: raíz del repo solo si el cwd no es "/".
    final cwd = Directory.current.path;
    if (cwd.isNotEmpty && cwd != '/' && cwd != sep) {
      candidates.add(Directory('$cwd${sep}ticket_payloads'));
    }

    final writable = <Directory>[];
    for (final dir in candidates) {
      try {
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final probe = File('${dir.path}${sep}.write_probe');
        await probe.writeAsString('ok', flush: true);
        await probe.delete();
        writable.add(dir);
      } catch (e) {
        errors.add('${dir.path}: $e');
      }
    }

    if (writable.isEmpty) {
      AppLogger.warn(
        'ConfirmSale: ticket_payloads sin dirs '
        'errors=[${errors.join(' | ')}]',
      );
    }
    return writable;
  }
}
