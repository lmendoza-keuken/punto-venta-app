import 'package:equatable/equatable.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';

abstract class PvsRegistrationState extends Equatable {
  const PvsRegistrationState();

  @override
  List<Object?> get props => [];
}

class PvsRegistrationInitial extends PvsRegistrationState {
  const PvsRegistrationInitial();
}

class PvsRegistrationPreloading extends PvsRegistrationState {
  const PvsRegistrationPreloading();
}

/// Ya existe una solicitud de alta para la empresa en sesión.
class PvsRegistrationAlreadySubmitted extends PvsRegistrationState {
  final PvsExistingRegistration registration;

  const PvsRegistrationAlreadySubmitted(this.registration);

  @override
  List<Object?> get props => [registration];
}

class PvsRegistrationReady extends PvsRegistrationState {
  final String? businessName;
  final String? ingresosBrutosNumber;
  final String? cuitNumber;
  final String? email;
  final String? address;
  final String? preloadNotice;
  final bool isSubmitting;
  final String? submitError;

  /// Progreso de subida 0.0 .. 1.0 (solo relevante si [isSubmitting]).
  final double uploadProgress;

  /// Si se abrió el wizard desde "Nueva solicitud", permite cancelar y volver.
  final PvsExistingRegistration? previousRegistration;

  const PvsRegistrationReady({
    this.businessName,
    this.ingresosBrutosNumber,
    this.cuitNumber,
    this.email,
    this.address,
    this.preloadNotice,
    this.isSubmitting = false,
    this.submitError,
    this.uploadProgress = 0,
    this.previousRegistration,
  });

  bool get canCancelNewRegistration => previousRegistration != null;

  PvsRegistrationReady copyWith({
    String? businessName,
    String? ingresosBrutosNumber,
    String? cuitNumber,
    String? email,
    String? address,
    String? preloadNotice,
    bool? isSubmitting,
    String? submitError,
    bool clearSubmitError = false,
    double? uploadProgress,
    PvsExistingRegistration? previousRegistration,
    bool clearPreviousRegistration = false,
  }) {
    return PvsRegistrationReady(
      businessName: businessName ?? this.businessName,
      ingresosBrutosNumber:
          ingresosBrutosNumber ?? this.ingresosBrutosNumber,
      cuitNumber: cuitNumber ?? this.cuitNumber,
      email: email ?? this.email,
      address: address ?? this.address,
      preloadNotice: preloadNotice ?? this.preloadNotice,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError:
          clearSubmitError ? null : (submitError ?? this.submitError),
      uploadProgress: uploadProgress ?? this.uploadProgress,
      previousRegistration: clearPreviousRegistration
          ? null
          : (previousRegistration ?? this.previousRegistration),
    );
  }

  @override
  List<Object?> get props => [
        businessName,
        ingresosBrutosNumber,
        cuitNumber,
        email,
        address,
        preloadNotice,
        isSubmitting,
        submitError,
        uploadProgress,
        previousRegistration,
      ];
}

class PvsRegistrationSubmitSuccess extends PvsRegistrationState {
  final String registrationId;

  const PvsRegistrationSubmitSuccess(this.registrationId);

  @override
  List<Object?> get props => [registrationId];
}
