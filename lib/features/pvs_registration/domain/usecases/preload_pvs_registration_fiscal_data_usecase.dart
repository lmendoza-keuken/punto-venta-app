import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/auth/data/datasources/auth_local_datasources.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/fiscal_issuer_data_repository.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_fiscal_preload.dart';

class PreloadPvsRegistrationFiscalDataUsecase {
  final FiscalIssuerDataRepository fiscalIssuerDataRepository;
  final AuthLocalDataSource authLocalDataSource;

  PreloadPvsRegistrationFiscalDataUsecase({
    required this.fiscalIssuerDataRepository,
    required this.authLocalDataSource,
  });

  Future<PvsFiscalPreload> call() async {
    final email = await authLocalDataSource.getCachedEmail();

    try {
      final fiscalData = await fiscalIssuerDataRepository.getFiscalIssuerData();
      final addressParts = <String>[
        if (fiscalData.address?.trim().isNotEmpty == true)
          fiscalData.address!.trim(),
        if (fiscalData.postalCode?.trim().isNotEmpty == true)
          fiscalData.postalCode!.trim(),
      ];
      return PvsFiscalPreload(
        businessName: fiscalData.fiscalName?.trim(),
        ingresosBrutosNumber: fiscalData.iibbCuit?.trim(),
        cuitNumber: fiscalData.cuit?.trim(),
        email: email?.trim(),
        address: addressParts.isEmpty ? null : addressParts.join(', '),
      );
    } catch (_) {
      AppLogger.info(
        'Sin datos fiscales para precarga en alta PVS; completar manualmente',
      );
      return PvsFiscalPreload(
        email: email?.trim(),
        notice:
            'No hay datos para precarga. Completá los campos manualmente.',
      );
    }
  }
}
