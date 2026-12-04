import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/fiscal_issuer_data_repository.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_fiscal_preload.dart';

class PreloadPvsRegistrationFiscalDataUsecase {
  final FiscalIssuerDataRepository fiscalIssuerDataRepository;

  PreloadPvsRegistrationFiscalDataUsecase(this.fiscalIssuerDataRepository);

  Future<PvsFiscalPreload> call() async {
    try {
      final fiscalData = await fiscalIssuerDataRepository.getFiscalIssuerData();
      return PvsFiscalPreload(
        businessName: fiscalData.fiscalName?.trim(),
        ingresosBrutosNumber: fiscalData.iibbCuit?.trim(),
        cuitNumber: fiscalData.cuit?.trim(),
      );
    } catch (_) {
      AppLogger.info(
        'Sin datos fiscales para precarga en alta PVS; completar manualmente',
      );
      return const PvsFiscalPreload(
        notice:
            'No hay datos para precarga. Completá los campos manualmente.',
      );
    }
  }
}
