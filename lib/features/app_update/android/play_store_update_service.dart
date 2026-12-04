import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:punto_venta_app/core/services/remote_config_service.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/app_update/presentation/cubit/play_flexible_update_cubit.dart';
import 'package:punto_venta_app/features/auth/data/datasources/auth_local_datasources.dart';
import 'package:punto_venta_app/injection_container.dart' as di;
import 'package:url_launcher/url_launcher.dart';

class PlayStoreUpdateService {
  PlayStoreUpdateService._();

  static bool _isChecking = false;

  static const String _defaultPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=ar.com.keuken.punto_venta_app&hl=es_AR';

  static Future<bool> checkAndHandleAppUpdate(BuildContext context) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    if (_isChecking) return true;
    _isChecking = true;

    try {
      final remoteConfigService = di.sl<RemoteConfigService>();
      await remoteConfigService.fetchConfig();

      final info = await PackageInfo.fromPlatform();
      final currentVersionInt = int.tryParse(info.buildNumber) ?? 0;

      final enterprise =
          await di.sl<AuthLocalDataSource>().getCachedEnterprise();
      final enterpriseId = enterprise?.id.toString() ?? '';

      final updateInfo = await remoteConfigService.getAppUpdateInfo(
        enterpriseId: enterpriseId,
      );

      final int? minVersionCode = updateInfo?['minVersionCode'] as int?;
      final int? currentVersionCode =
          updateInfo?['currentVersionCode'] as int?;
      final String updateUrl =
          (updateInfo?['updateUrl'] as String?) ?? _defaultPlayStoreUrl;

      final bool isCurrentAtLeastMin =
          minVersionCode == null ? true : currentVersionInt >= minVersionCode;
      final bool isCurrentLatest = currentVersionCode == null
          ? true
          : currentVersionInt >= currentVersionCode;

      AppLogger.info(
        'PlayUpdate: build=$currentVersionInt enterprise=$enterpriseId '
        'min=$minVersionCode current=$currentVersionCode '
        'atLeastMin=$isCurrentAtLeastMin latest=$isCurrentLatest',
      );

      if (!isCurrentAtLeastMin) {
        if (context.mounted) {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => PopScope(
              canPop: false,
              child: AlertDialog(
                title: const Text('Actualización obligatoria'),
                content: const Text(
                  'Debes actualizar la app para continuar.',
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      launchUrl(
                        Uri.parse(updateUrl),
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    child: const Text('Actualizar'),
                  ),
                ],
              ),
            ),
          );
          SystemNavigator.pop();
        }
        return false;
      }

      if (kDebugMode && !isCurrentLatest) {
        if (context.mounted) {
          await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Actualización disponible'),
              content: const Text(
                'Hay una nueva versión de la app disponible. ¿Deseas actualizar?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Omitir'),
                ),
                TextButton(
                  onPressed: () {
                    launchUrl(
                      Uri.parse(updateUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  child: const Text('Actualizar'),
                ),
              ],
            ),
          );
        }
      }

      try {
        final appUpdateInfo = await InAppUpdate.checkForUpdate();
        if (appUpdateInfo.updateAvailability ==
            UpdateAvailability.updateAvailable) {
          await InAppUpdate.startFlexibleUpdate();
          await Future<void>.delayed(const Duration(seconds: 2));
          final latestInfo = await InAppUpdate.checkForUpdate();
          if (latestInfo.installStatus == InstallStatus.downloaded &&
              context.mounted) {
            context.read<PlayFlexibleUpdateCubit>().markFlexibleDownloaded();
          }
        } else if (appUpdateInfo.installStatus == InstallStatus.downloaded &&
            context.mounted) {
          context.read<PlayFlexibleUpdateCubit>().markFlexibleDownloaded();
        }
      } catch (e, stackTrace) {
        AppLogger.error(
          'PlayUpdate: native in-app update check failed',
          e,
          stackTrace,
        );
      }

      return true;
    } catch (e, stackTrace) {
      AppLogger.error('PlayUpdate: checkAndHandleAppUpdate failed', e, stackTrace);
      return true;
    } finally {
      _isChecking = false;
    }
  }
}
