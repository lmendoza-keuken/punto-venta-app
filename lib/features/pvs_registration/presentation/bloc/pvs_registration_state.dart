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

/// Ya existen solicitudes de alta para la empresa en sesión.
class PvsRegistrationAlreadySubmitted extends PvsRegistrationState {
  /// Más recientes primero.
  final List<PvsExistingRegistration> registrations;

  const PvsRegistrationAlreadySubmitted(this.registrations);

  PvsExistingRegistration? get latest =>
      registrations.isEmpty ? null : registrations.first;

  @override
  List<Object?> get props => [registrations];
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
  final List<PvsExistingRegistration>? previousRegistrations;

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
    this.previousRegistrations,
  });

  bool get canCancelNewRegistration =>
      previousRegistrations != null && previousRegistrations!.isNotEmpty;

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
    List<PvsExistingRegistration>? previousRegistrations,
    bool clearPreviousRegistrations = false,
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
      previousRegistrations: clearPreviousRegistrations
          ? null
          : (previousRegistrations ?? this.previousRegistrations),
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
        previousRegistrations,
      ];
}

class PvsRegistrationSubmitSuccess extends PvsRegistrationState {
  final String registrationId;

  const PvsRegistrationSubmitSuccess(this.registrationId);

  @override
  List<Object?> get props => [registrationId];
}
