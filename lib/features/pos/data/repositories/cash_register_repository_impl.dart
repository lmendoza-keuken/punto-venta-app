import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/auth/data/mocks/auth_testing_mock.dart';
import 'package:punto_venta_app/features/pos/domain/entities/cash_register_status.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/cash_register_repository.dart';
import 'package:punto_venta_app/features/pos/data/datasources/pdv_remote_datasource.dart';

class CashRegisterRepositoryImpl implements CashRegisterRepository {
  final PdvRemoteDataSource remoteDataSource;

  CashRegisterRepositoryImpl({required this.remoteDataSource});

  @override
  Future<CashRegisterStatus> getStatus() async {
    final mock = tryReadMockCashRegisterStatus();
    if (mock != null) {
      AppLogger.info(
        'CashRegisterRepository.getStatus MOCK status=${mock.status}',
      );
      return mock.toEntity();
    }

    final model = await remoteDataSource.fetchCashRegisterStatus();
    return model.toEntity();
  }

  @override
  Future<CashRegisterStatus> openRegister() async {
    final mock = tryUpdateMockCashRegisterStatus('OPEN');
    if (mock != null) {
      AppLogger.info('CashRegisterRepository.openRegister MOCK');
      return mock.toEntity();
    }

    const status = CashRegisterStatus(status: 'OPEN');
    final model = await remoteDataSource.updateCashRegisterStatus(status);
    return model.toEntity();
  }

  @override
  Future<CashRegisterStatus> closeRegister() async {
    final mock = tryUpdateMockCashRegisterStatus('CLOSED');
    if (mock != null) {
      AppLogger.info('CashRegisterRepository.closeRegister MOCK');
      return mock.toEntity();
    }

    const status = CashRegisterStatus(status: 'CLOSED');
    final model = await remoteDataSource.updateCashRegisterStatus(status);
    return model.toEntity();
  }
}
