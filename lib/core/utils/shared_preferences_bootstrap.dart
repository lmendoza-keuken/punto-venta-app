import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Carga [SharedPreferences] y, en desktop, recupera si el JSON local está corrupto.
class SharedPreferencesBootstrap {
  SharedPreferencesBootstrap._();

  static const _fileName = 'shared_preferences.json';

  static Future<SharedPreferences> load() async {
    try {
      return await SharedPreferences.getInstance();
    } on FormatException catch (e, st) {
      AppLogger.warn(
        'SharedPreferences: FormatException al cargar — intentando recuperar. $e',
      );
      AppLogger.error('SharedPreferences: detalle parse', e, st);
      return _recoverAndRetry(e);
    } catch (e, st) {
      // Algunos embeds reportan el fallo de json.decode envuelto.
      if (!_looksLikeJsonParseFailure(e)) rethrow;
      AppLogger.warn(
        'SharedPreferences: error de parse al cargar — intentando recuperar. $e',
      );
      AppLogger.error('SharedPreferences: detalle parse', e, st);
      return _recoverAndRetry(e);
    }
  }

  static bool _looksLikeJsonParseFailure(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('formatexception') ||
        text.contains('unexpected character') ||
        text.contains('unexpected end of input');
  }

  static Future<SharedPreferences> _recoverAndRetry(Object original) async {
    if (kIsWeb || !(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      throw original;
    }

    final prefsPath = await _prefsFilePath();
    if (prefsPath == null) {
      AppLogger.warn(
        'SharedPreferences: no se pudo resolver la ruta del archivo; '
        'rethrow del error original',
      );
      throw original;
    }

    final file = File(prefsPath);
    AppLogger.warn('SharedPreferences: archivo corrupto en $prefsPath');

    if (await file.exists()) {
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final backupPath = p.join(
        file.parent.path,
        'shared_preferences.corrupt.$stamp.json',
      );
      try {
        await file.rename(backupPath);
        AppLogger.warn(
          'SharedPreferences: backup de diagnóstico en $backupPath',
        );
      } catch (renameError) {
        AppLogger.warn(
          'SharedPreferences: rename falló ($renameError); borrando original',
        );
        try {
          await file.delete();
          AppLogger.warn('SharedPreferences: archivo original borrado');
        } catch (deleteError) {
          AppLogger.error(
            'SharedPreferences: no se pudo quitar el archivo corrupto',
            deleteError,
          );
          throw original;
        }
      }
    } else {
      AppLogger.warn(
        'SharedPreferences: el archivo no existe en $prefsPath '
        '(igual se reintenta getInstance)',
      );
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      AppLogger.warn(
        'SharedPreferences: recuperado OK tras limpiar corrupto '
        '(cache local de esta máquina se perdió). path=$prefsPath',
      );
      return prefs;
    } catch (e, st) {
      AppLogger.error(
        'SharedPreferences: reintento falló tras recovery',
        e,
        st,
      );
      rethrow;
    }
  }

  static Future<String?> _prefsFilePath() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return p.join(dir.path, _fileName);
    } catch (e, st) {
      AppLogger.error(
        'SharedPreferences: getApplicationSupportDirectory falló',
        e,
        st,
      );
      return null;
    }
  }
}
