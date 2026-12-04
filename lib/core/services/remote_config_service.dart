import 'dart:convert';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:punto_venta_app/core/config/remote_config_params.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';

class RemoteConfigService {
  RemoteConfigService({FirebaseRemoteConfig? remoteConfig})
      : _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  final FirebaseRemoteConfig _remoteConfig;

  static const String appUpdateKey = 'punto_venta';

  Future<void> fetchConfig() async {
    try {
      await _remoteConfig.fetchAndActivate();
    } catch (e, stackTrace) {
      AppLogger.error('RemoteConfig fetch error', e, stackTrace);
    }
  }

  
  Future<Map<String, dynamic>?> getAppUpdateInfo({
    required String enterpriseId,
  }) async {
    final configString =
        _remoteConfig.getString(RemoteConfigParams.appUpdateData);
    if (configString.isEmpty) return null;

    try {
      final Map<String, dynamic> data =
          jsonDecode(configString) as Map<String, dynamic>;
      if (!data.containsKey(appUpdateKey)) return null;
      final appInfo = data[appUpdateKey] as Map<String, dynamic>;

      final int? appMinVersionCode = _asInt(appInfo['minVersionCode']);

      final enterprises = appInfo['enterprises'] as List<dynamic>?;
      if (enterprises == null) return null;

      final matchedEnterprise =
          enterprises.cast<Map<String, dynamic>>().firstWhere(
                (e) => e['enterprise'].toString() == enterpriseId.toString(),
                orElse: () => <String, dynamic>{},
              );
      if (matchedEnterprise.isEmpty) return null;

      final int? enterpriseMinVersionCode =
          _asInt(matchedEnterprise['minVersionCode']);

      final int? finalMinVersionCode;
      if (appMinVersionCode != null && enterpriseMinVersionCode != null) {
        finalMinVersionCode = appMinVersionCode > enterpriseMinVersionCode
            ? appMinVersionCode
            : enterpriseMinVersionCode;
      } else {
        finalMinVersionCode = appMinVersionCode ?? enterpriseMinVersionCode;
      }

      return {
        'minVersionCode': finalMinVersionCode,
        'currentVersionCode': _asInt(matchedEnterprise['currentVersionCode']),
        'updateUrl': appInfo['updateUrl'] as String?,
      };
    } catch (e, stackTrace) {
      AppLogger.error('RemoteConfig getAppUpdateInfo parse error', e, stackTrace);
      return null;
    }
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
