import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/repositories/pvs_registration_repository.dart';

class GetLatestPvsRegistrationUsecase {
  GetLatestPvsRegistrationUsecase(this._repository);

  final PvsRegistrationRepository _repository;

  Future<PvsExistingRegistration?> call() {
    return _repository.getLatestRegistration();
  }
}
