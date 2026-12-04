import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/preload_pvs_registration_fiscal_data_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/submit_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_event.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_state.dart';

class PvsRegistrationBloc
    extends Bloc<PvsRegistrationEvent, PvsRegistrationState> {
  final PreloadPvsRegistrationFiscalDataUsecase
      preloadPvsRegistrationFiscalDataUsecase;
  final SubmitPvsRegistrationUsecase submitPvsRegistrationUsecase;

  PvsRegistrationBloc({
    required this.preloadPvsRegistrationFiscalDataUsecase,
    required this.submitPvsRegistrationUsecase,
  }) : super(const PvsRegistrationInitial()) {
    on<PreloadPvsRegistrationFiscalDataRequested>(_onPreload);
    on<SubmitPvsRegistrationRequested>(_onSubmit);
    on<ClearPvsRegistrationSubmitError>(_onClearSubmitError);
  }

  Future<void> _onPreload(
    PreloadPvsRegistrationFiscalDataRequested event,
    Emitter<PvsRegistrationState> emit,
  ) async {
    emit(const PvsRegistrationPreloading());
    final preload = await preloadPvsRegistrationFiscalDataUsecase();
    emit(
      PvsRegistrationReady(
        businessName: preload.businessName,
        ingresosBrutosNumber: preload.ingresosBrutosNumber,
        cuitNumber: preload.cuitNumber,
        preloadNotice: preload.notice,
      ),
    );
  }

  Future<void> _onSubmit(
    SubmitPvsRegistrationRequested event,
    Emitter<PvsRegistrationState> emit,
  ) async {
    final current = state;
    if (current is! PvsRegistrationReady) return;

    emit(current.copyWith(isSubmitting: true, clearSubmitError: true));

    try {
      final registrationId = await submitPvsRegistrationUsecase(event.draft);

      emit(PvsRegistrationSubmitSuccess(registrationId));
      emit(current.copyWith(isSubmitting: false, clearSubmitError: true));
    } catch (e, stackTrace) {
      AppLogger.error('Error al enviar alta PVS', e, stackTrace);
      emit(
        current.copyWith(
          isSubmitting: false,
          submitError: 'No se pudo enviar la solicitud. Intentá de nuevo.',
        ),
      );
    }
  }

  void _onClearSubmitError(
    ClearPvsRegistrationSubmitError event,
    Emitter<PvsRegistrationState> emit,
  ) {
    final current = state;
    if (current is! PvsRegistrationReady) return;
    emit(current.copyWith(clearSubmitError: true));
  }
}
