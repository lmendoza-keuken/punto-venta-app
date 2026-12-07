import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/repositories/pvs_registration_repository.dart';

class ListPvsRegistrationsUsecase {
  ListPvsRegistrationsUsecase(this._repository);

  final PvsRegistrationRepository _repository;

  /// Solicitudes de la empresa, más recientes primero.
  Future<List<PvsExistingRegistration>> call() {
    return _repository.listRegistrations();
  }
}
