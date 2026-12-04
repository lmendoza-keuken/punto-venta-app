import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:pdfx/pdfx.dart';
import 'package:punto_venta_app/core/config/feature_flags.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';

class DniOcrResult {
  const DniOcrResult({
    required this.isValid,
    required this.message,
  });

  final bool isValid;
  final String message;

  static const ok = DniOcrResult(isValid: true, message: '');
}

class CertificateEmissionResult {
  const CertificateEmissionResult({
    required this.isValid,
    required this.message,
    this.emissionDate,
  });

  final bool isValid;
  final String message;
  final DateTime? emissionDate;

  static const maxAge = Duration(days: 90);
}

/// OCR para DNI y fecha de emisión de constancias (Android/iOS).
///
/// On/off: [FeatureFlags.enablePvsDniOcr] / [FeatureFlags.enablePvsCertificateOcr].
class PvsDocumentOcrValidator {
  PvsDocumentOcrValidator();

  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<DniOcrResult> validateDniImage(
    String imagePath, {
    String? side,
  }) async {
    if (!FeatureFlags.enablePvsDniOcr) {
      AppLogger.info('PvsOcr DNI skipped (enablePvsDniOcr=false)');
      return const DniOcrResult(isValid: true, message: '');
    }

    if (!isSupported) {
      AppLogger.info('PvsOcr DNI skipped (platform unsupported)');
      return const DniOcrResult(isValid: true, message: '');
    }

    try {
      final text = await _recognizeTextFromImage(imagePath);
      final normalized = _normalize(text);
      AppLogger.info(
        'PvsOcr DNI side=${side ?? "-"} chars=${text.length} '
        'raw=${_clip(text)}',
      );
      AppLogger.info('PvsOcr DNI normalized=${_clip(normalized)}');

      if (normalized.length < 15) {
        AppLogger.warn('PvsOcr DNI reject=too_short');
        return const DniOcrResult(
          isValid: false,
          message:
              'No se pudo leer el DNI. Sacá otra foto con mejor luz y enfoque.',
        );
      }

      final hasFullTitle =
          normalized.contains('documento nacional de identidad');
      final hasInstitution =
          normalized.contains('registro nacional de las personas') ||
              normalized.contains('ministerio del interior') ||
              normalized.contains('republica argentina');
      final fieldHits = [
        'apellido',
        'nombre',
        'documento',
      ].where(normalized.contains).length;
      final hasDocNumber = RegExp(r'\b\d{1,2}[.\s]?\d{3}[.\s]?\d{3}\b')
              .hasMatch(normalized) ||
          RegExp(r'\b\d{7,8}\b').hasMatch(normalized);

      final looksLikeDni = hasFullTitle ||
          (hasInstitution && fieldHits >= 2 && hasDocNumber);

      AppLogger.info(
        'PvsOcr DNI hasFullTitle=$hasFullTitle institution=$hasInstitution '
        'fieldHits=$fieldHits docNumber=$hasDocNumber looksLikeDni=$looksLikeDni',
      );

      if (!looksLikeDni) {
        return const DniOcrResult(
          isValid: false,
          message:
              'La imagen no parece un DNI argentino. '
              'Volvé a sacar la foto con mejor luz y el documento completo.',
        );
      }
      return DniOcrResult.ok;
    } catch (e, st) {
      AppLogger.error('DNI OCR failed', e, st);
      return const DniOcrResult(
        isValid: false,
        message: 'Error al validar el DNI. Intentá de nuevo.',
      );
    }
  }

  Future<CertificateEmissionResult> validateCertificateEmission(
    String filePath,
  ) async {
    if (!FeatureFlags.enablePvsCertificateOcr) {
      AppLogger.info(
        'PvsOcr constancia skipped (enablePvsCertificateOcr=false)',
      );
      return const CertificateEmissionResult(isValid: true, message: '');
    }

    if (!isSupported) {
      AppLogger.info('PvsOcr constancia skipped (platform unsupported)');
      return const CertificateEmissionResult(isValid: true, message: '');
    }

    try {
      final text = await _recognizeTextFromDocument(filePath);
      final normalized = _normalize(text);
      AppLogger.info(
        'PvsOcr constancia chars=${text.length} raw=${_clip(text)}',
      );
      AppLogger.info('PvsOcr constancia normalized=${_clip(normalized)}');

      final emission = _extractEmissionDate(normalized);
      AppLogger.info(
        'PvsOcr constancia emissionDate='
        '${emission == null ? "null" : _formatDate(emission)}',
      );
      if (emission == null) {
        return const CertificateEmissionResult(
          isValid: false,
          message:
              'No se encontró la fecha de emisión en la constancia. '
              'Verificá que diga “Fecha Emisión” y esté legible.',
        );
      }

      final age = DateTime.now().difference(emission);
      if (age > CertificateEmissionResult.maxAge) {
        return CertificateEmissionResult(
          isValid: false,
          message:
              'La constancia debe tener menos de 3 meses de emisión '
              '(emisión: ${_formatDate(emission)}).',
          emissionDate: emission,
        );
      }

      return CertificateEmissionResult(
        isValid: true,
        message: '',
        emissionDate: emission,
      );
    } catch (e, st) {
      AppLogger.error('Certificate OCR failed', e, st);
      return const CertificateEmissionResult(
        isValid: false,
        message: 'Error al validar la constancia. Intentá de nuevo.',
      );
    }
  }

  Future<String> _recognizeTextFromDocument(String filePath) async {
    final ext = p.extension(filePath).toLowerCase();
    if (ext == '.pdf') {
      final imagePath = await _renderPdfFirstPage(filePath);
      try {
        return await _recognizeTextFromImage(imagePath);
      } finally {
        try {
          await File(imagePath).delete();
        } catch (_) {}
      }
    }
    return _recognizeTextFromImage(filePath);
  }

  Future<String> _recognizeTextFromImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      return recognized.text;
    } finally {
      await recognizer.close();
    }
  }

  Future<String> _renderPdfFirstPage(String pdfPath) async {
    final doc = await PdfDocument.openFile(pdfPath);
    try {
      final page = await doc.getPage(1);
      try {
        final pageImage = await page.render(
          width: page.width * 2,
          height: page.height * 2,
          format: PdfPageImageFormat.png,
        );
        if (pageImage == null) {
          throw StateError('No se pudo renderizar la página del PDF');
        }
        final dir = await Directory.systemTemp.createTemp('pvs_ocr_');
        final outPath = p.join(dir.path, 'page0.png');
        await File(outPath).writeAsBytes(pageImage.bytes);
        return outPath;
      } finally {
        await page.close();
      }
    } finally {
      await doc.close();
    }
  }

  DateTime? _extractEmissionDate(String normalizedText) {
    final patterns = <RegExp>[
      RegExp(
        r'fecha\s*de?\s*emision\s*:?\s*(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?)?',
      ),
      RegExp(
        r'emitida\s*(?:el)?\s*:?\s*(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})',
      ),
      RegExp(
        r'(?<!de\s)emision\s*:?\s*(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})',
      ),
      RegExp(
        r'fecha\s*de?\s*emision\s*:?\s*(\d{4}[/-]\d{1,2}[/-]\d{1,2})',
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(normalizedText);
      if (match == null) continue;
      final parsed = _parseDate(match.group(1)!);
      if (parsed != null) return parsed;
    }
    return null;
  }

  DateTime? _parseDate(String value) {
    final v = value.trim();
    final slash = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})$');
    final iso = RegExp(r'^(\d{4})[/-](\d{1,2})[/-](\d{1,2})$');

    final m1 = slash.firstMatch(v);
    if (m1 != null) {
      final d = int.parse(m1.group(1)!);
      final m = int.parse(m1.group(2)!);
      var y = int.parse(m1.group(3)!);
      if (y < 100) y += 2000;
      return DateTime(y, m, d);
    }
    final m2 = iso.firstMatch(v);
    if (m2 != null) {
      final y = int.parse(m2.group(1)!);
      final m = int.parse(m2.group(2)!);
      final d = int.parse(m2.group(3)!);
      return DateTime(y, m, d);
    }
    return null;
  }

  String _normalize(String input) {
    final lower = input.toLowerCase();
    const from = 'áéíóúüñ';
    const to = 'aeiouun';
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      final idx = from.indexOf(ch);
      buffer.write(idx >= 0 ? to[idx] : ch);
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/'
      '${d.year}';

  String _clip(String value, {int max = 1200}) {
    final compact = value.replaceAll('\n', '⏎');
    if (compact.length <= max) return compact;
    return '${compact.substring(0, max)}…(+${compact.length - max})';
  }
}
