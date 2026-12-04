import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/repositories/pvs_registration_repository.dart';

class DeletePvsRegistrationUsecase {
  DeletePvsRegistrationUsecase(this._repository);

  final PvsRegistrationRepository _repository;

  Future<void> call(PvsExistingRegistration registration) {
    return _repository.deleteRegistration(registration);
  }
}
