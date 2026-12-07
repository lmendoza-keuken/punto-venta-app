import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:punto_venta_app/app/routes/route_paths.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_member_dni_draft.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_registration_draft.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/services/pvs_document_ocr_validator.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/services/pvs_location_service.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_bloc.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_event.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_state.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/account_type_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/commerce_data_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/documents_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/identity_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/photo_source_sheet.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/pvs_registration_logo.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_form_header.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_nav_buttons.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_preload_banner.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_status_view.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_step_indicator.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/storefront_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/submission_progress_dialog.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/submission_sent_dialog.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

/// Alta de cuenta PVS: Monotributista / RI / Sociedades + OCR.
class UserRegistrationPage extends StatefulWidget {
  const UserRegistrationPage({super.key});

  @override
  State<UserRegistrationPage> createState() => _UserRegistrationPageState();
}

class _UserRegistrationPageState extends State<UserRegistrationPage> {
  static const int _totalSteps = 5;
  static const int _maxStorefrontPhotos = 3;

  final _commerceFormKey = GlobalKey<FormState>();
  final _documentsFormKey = GlobalKey<FormState>();
  final _ocr = di.sl<PvsDocumentOcrValidator>();
  final _locationService = di.sl<PvsLocationService>();

  final _fantasyNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _contactNameController = TextEditingController();
  final _cuitNumberController = TextEditingController();
  final _iibbNumberController = TextEditingController();

  PvsAccountType? _accountType;
  PickedLocalFile? _dniFront;
  PickedLocalFile? _dniBack;
  final List<MemberDniPick> _members = [MemberDniPick()];
  PickedLocalFile? _cuitCertificate;
  PickedLocalFile? _iibbCertificate;
  PickedLocalFile? _estatuto;
  PickedLocalFile? _actaDirectorio;
  PickedLocalFile? _poderes;
  PickedLocalFile? _designacionCargos;
  final List<PickedLocalFile> _storefrontPhotos = [];
  DateTime? _certificateEmissionDate;
  double? _latitude;
  double? _longitude;
  bool _locating = false;

  String? _preloadedBusinessName;

  int _currentStep = 0;
  bool _preloadApplied = false;
  bool _validatingOcr = false;
  bool _uploadDialogVisible = false;

  static const _stepTitles = [
    'Tipo de cuenta',
    'Datos del comercio',
    'Identidad',
    'Documentación',
    'Fotos del local',
  ];

  static const _stepSubtitles = [
    'Elegí Monotributista, RI o Sociedades',
    'Fantasía, email, celular y domicilio',
    'Fotos del DNI (frente y dorso)',
    'Constancias o documentación societaria',
    'Hasta 3 fotos del frente del local',
  ];

  @override
  void dispose() {
    _fantasyNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _contactNameController.dispose();
    _cuitNumberController.dispose();
    _iibbNumberController.dispose();
    super.dispose();
  }

  void _resetWizardLocalState() {
    _currentStep = 0;
    _accountType = null;
    _dniFront = null;
    _dniBack = null;
    _members
      ..clear()
      ..add(MemberDniPick());
    _cuitCertificate = null;
    _iibbCertificate = null;
    _estatuto = null;
    _actaDirectorio = null;
    _poderes = null;
    _designacionCargos = null;
    _storefrontPhotos.clear();
    _certificateEmissionDate = null;
    _latitude = null;
    _longitude = null;
    _locating = false;
    _validatingOcr = false;
    _preloadApplied = false;
    _fantasyNameController.clear();
    _phoneController.clear();
    _contactNameController.clear();
    _cuitNumberController.clear();
    _iibbNumberController.clear();
    // email/address/cuit/iibb se rellenan en _applyPreload
  }

  void _applyPreload(PvsRegistrationReady state) {
    if (_preloadApplied) return;
    _preloadApplied = true;
    _preloadedBusinessName = state.businessName;
    if (state.email != null && state.email!.isNotEmpty) {
      _emailController.text = state.email!;
    }
    if (state.address != null && state.address!.isNotEmpty) {
      _addressController.text = state.address!;
    }
    if (state.cuitNumber != null && state.cuitNumber!.isNotEmpty) {
      _cuitNumberController.text = state.cuitNumber!;
    }
    if (state.ingresosBrutosNumber != null &&
        state.ingresosBrutosNumber!.isNotEmpty) {
      _iibbNumberController.text = state.ingresosBrutosNumber!;
    }
  }

  Future<void> _applyGeoPoint(Future<PvsGeoPoint> Function() fetch) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final point = await fetch();
      if (!mounted) return;
      setState(() {
        _latitude = point.latitude;
        _longitude = point.longitude;
      });
    } catch (e) {
      if (!mounted) return;
      _showRequiredSnack(
        e is StateError ? e.message : 'No se pudieron obtener las coordenadas.',
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _searchAddressOnMap() {
    return _applyGeoPoint(
      () => _locationService.geocodeAddress(_addressController.text),
    );
  }

  Future<void> _captureLocation() {
    return _applyGeoPoint(_locationService.getCurrentCoordinates);
  }

  void _showRequiredSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showInfoSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<PickedLocalFile?> _pickPhoto() async {
    final photos = await _pickPhotos(maxCount: 1);
    return photos.isEmpty ? null : photos.first;
  }

  /// Cámara: 1 foto. Galería: hasta [maxCount] en una sola selección.
  Future<List<PickedLocalFile>> _pickPhotos({required int maxCount}) async {
    if (maxCount <= 0) return const [];

    final choice = await showPhotoSourceSheet(context);
    if (!mounted || choice == null) return const [];

    switch (choice) {
      case PhotoSource.camera:
        try {
          final xFile = await ImagePicker().pickImage(
            source: ImageSource.camera,
            imageQuality: 85,
          );
          if (!mounted || xFile == null) return const [];
          final size = await File(xFile.path).length();
          return [PickedLocalFile.fromXFile(xFile, size: size)];
        } catch (_) {
          if (!mounted) return const [];
          final isDesktop = !kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.windows ||
                  defaultTargetPlatform == TargetPlatform.linux ||
                  defaultTargetPlatform == TargetPlatform.macOS);
          _showRequiredSnack(
            isDesktop
                ? 'La cámara no está disponible. Usá galería.'
                : 'No se pudo abrir la cámara',
          );
          return const [];
        }
      case PhotoSource.gallery:
        return _pickGalleryPhotos(maxCount: maxCount);
    }
  }

  Future<List<PickedLocalFile>> _pickGalleryPhotos({
    required int maxCount,
  }) async {
    final isDesktop = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.macOS);

    // En Android/iOS, ImagePicker.pickMultiImage es el que respeta
    // la selección múltiple de la galería (FilePicker a menudo devolvía 1).
    if (!isDesktop) {
      try {
        final xFiles = await ImagePicker().pickMultiImage(
          imageQuality: 85,
          limit: maxCount,
        );
        if (!mounted || xFiles.isEmpty) return const [];
        final picked = <PickedLocalFile>[];
        for (final xFile in xFiles.take(maxCount)) {
          final size = await File(xFile.path).length();
          picked.add(PickedLocalFile.fromXFile(xFile, size: size));
        }
        return picked;
      } catch (_) {
        // Fallback a FilePicker si el picker nativo falla.
      }
    }

    if (maxCount == 1) {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (!mounted || file == null) return const [];
      return [PickedLocalFile.fromPlatformFile(file)];
    }

    final files = await FilePicker.pickFiles(type: FileType.image);
    if (!mounted || files.isEmpty) return const [];
    final selected = files.take(maxCount).toList();
    if (files.length > maxCount) {
      _showInfoSnack(
        'Solo se pueden adjuntar $maxCount fotos. '
        'Se tomaron las primeras $maxCount.',
      );
    }
    return selected.map(PickedLocalFile.fromPlatformFile).toList();
  }

  Future<PickedLocalFile?> _pickDocumentFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    if (!mounted || file == null) return null;
    return PickedLocalFile.fromPlatformFile(file);
  }

  Future<PickedLocalFile?> _pickPdfOnly() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (!mounted || file == null) return null;
    return PickedLocalFile.fromPlatformFile(file);
  }

  Future<bool> _validateDniPath(String? path, {required String side}) async {
    if (path == null || path.isEmpty) return false;
    setState(() => _validatingOcr = true);
    try {
      final result = await _ocr.validateDniImage(path, side: side);
      if (!result.isValid) {
        _showRequiredSnack(result.message);
        return false;
      }
      if (result.message.isNotEmpty) {
        _showInfoSnack(result.message);
      }
      return true;
    } finally {
      if (mounted) setState(() => _validatingOcr = false);
    }
  }

  Future<bool> _validateCertificatePath(String? path) async {
    if (path == null || path.isEmpty) return false;
    setState(() => _validatingOcr = true);
    try {
      final result = await _ocr.validateCertificateEmission(path);
      if (!result.isValid) {
        _showRequiredSnack(result.message);
        return false;
      }
      _certificateEmissionDate = result.emissionDate;
      if (result.message.isNotEmpty) {
        _showInfoSnack(result.message);
      }
      return true;
    } finally {
      if (mounted) setState(() => _validatingOcr = false);
    }
  }

  Future<void> _pickAndValidateDniFront() async {
    final file = await _pickPhoto();
    if (file?.path == null) return;
    final ok = await _validateDniPath(file!.path, side: 'front');
    if (!ok || !mounted) return;
    setState(() => _dniFront = file);
  }

  Future<void> _pickAndValidateDniBack() async {
    final file = await _pickPhoto();
    if (file?.path == null) return;
    final ok = await _validateDniPath(file!.path, side: 'back');
    if (!ok || !mounted) return;
    setState(() => _dniBack = file);
  }

  Future<void> _pickMemberFront(int index) async {
    final file = await _pickPhoto();
    if (file?.path == null) return;
    final ok = await _validateDniPath(file!.path, side: 'front');
    if (!ok || !mounted) return;
    setState(() => _members[index].front = file);
  }

  Future<void> _pickMemberBack(int index) async {
    final file = await _pickPhoto();
    if (file?.path == null) return;
    final ok = await _validateDniPath(file!.path, side: 'back');
    if (!ok || !mounted) return;
    setState(() => _members[index].back = file);
  }

  Future<void> _pickCuitCertificate() async {
    final file = await _pickDocumentFile();
    if (file?.path == null) return;
    final ok = await _validateCertificatePath(file!.path);
    if (!ok || !mounted) return;
    setState(() => _cuitCertificate = file);
  }

  Future<void> _pickIibbCertificate() async {
    final file = await _pickDocumentFile();
    if (file?.path == null) return;
    final ok = await _validateCertificatePath(file!.path);
    if (!ok || !mounted) return;
    setState(() => _iibbCertificate = file);
  }

  Future<bool> _validateCurrentStep() async {
    switch (_currentStep) {
      case 0:
        if (_accountType == null) {
          _showRequiredSnack('Seleccioná el tipo de cuenta');
          return false;
        }
        return true;
      case 1:
        return _commerceFormKey.currentState?.validate() ?? false;
      case 2:
        if (_accountType!.requiresSingleDni) {
          if (_dniFront?.path == null || _dniBack?.path == null) {
            _showRequiredSnack('Adjuntá DNI frente y dorso');
            return false;
          }
          return true;
        }
        if (_members.isEmpty ||
            _members.any((m) => m.front?.path == null || m.back?.path == null)) {
          _showRequiredSnack(
            'Adjuntá frente y dorso del DNI de cada miembro',
          );
          return false;
        }
        return true;
      case 3:
        switch (_accountType!) {
          case PvsAccountType.monotributista:
            if (!(_documentsFormKey.currentState?.validate() ?? false)) {
              return false;
            }
            if (_cuitCertificate?.path == null) {
              _showRequiredSnack('Adjuntá la constancia de CUIT');
              return false;
            }
            return true;
          case PvsAccountType.responsableInscripto:
            if (!(_documentsFormKey.currentState?.validate() ?? false)) {
              return false;
            }
            if (_iibbCertificate?.path == null) {
              _showRequiredSnack('Adjuntá la constancia de Ingresos Brutos');
              return false;
            }
            return true;
          case PvsAccountType.sociedades:
            if (_estatuto?.path == null ||
                _actaDirectorio?.path == null ||
                _designacionCargos?.path == null) {
              _showRequiredSnack(
                'Adjuntá estatuto, acta de directorio y designación de cargos',
              );
              return false;
            }
            return true;
        }
      case 4:
        if (_storefrontPhotos.isEmpty) {
          _showRequiredSnack('Adjuntá al menos una foto del local');
          return false;
        }
        return true;
      default:
        return false;
    }
  }

  Future<void> _goToNextStep() async {
    if (_validatingOcr) return;
    final ok = await _validateCurrentStep();
    if (!ok || !mounted) return;

    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      return;
    }
    _submitRegistration();
  }

  void _goToPreviousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  void _submitRegistration() {
    final type = _accountType!;
    final storefrontPaths = _storefrontPhotos
        .map((e) => e.path)
        .whereType<String>()
        .where((path) => path.isNotEmpty)
        .toList();
    if (storefrontPaths.length != _storefrontPhotos.length) {
      _showRequiredSnack(
        'No se pudo leer alguna foto del local. Volvé a adjuntarla.',
      );
      return;
    }

    final members = <PvsMemberDniDraft>[];
    if (type.requiresMemberDnis) {
      for (final m in _members) {
        members.add(
          PvsMemberDniDraft(
            dniFrontPath: m.front!.path!,
            dniBackPath: m.back!.path!,
          ),
        );
      }
    }

    context.read<PvsRegistrationBloc>().add(
          SubmitPvsRegistrationRequested(
            PvsRegistrationDraft(
              accountType: type,
              fantasyName: _fantasyNameController.text.trim(),
              email: _emailController.text.trim(),
              phone: _phoneController.text.trim(),
              address: _addressController.text.trim(),
              latitude: _latitude,
              longitude: _longitude,
              businessName: _preloadedBusinessName,
              cuitNumber: type.requiresCuitCertificate
                  ? _cuitNumberController.text.trim()
                  : null,
              ingresosBrutosNumber: type.requiresIibbCertificate
                  ? _iibbNumberController.text.trim()
                  : null,
              storefrontPhotoPaths: storefrontPaths,
              dniFrontPath: type.requiresSingleDni ? _dniFront?.path : null,
              dniBackPath: type.requiresSingleDni ? _dniBack?.path : null,
              members: members,
              contactName: type == PvsAccountType.sociedades
                  ? _contactNameController.text.trim()
                  : null,
              cuitCertificatePath: type.requiresCuitCertificate
                  ? _cuitCertificate?.path
                  : null,
              iibbCertificatePath: type.requiresIibbCertificate
                  ? _iibbCertificate?.path
                  : null,
              certificateEmissionDate: _certificateEmissionDate,
              estatutoPath:
                  type.requiresSocietyDocs ? _estatuto?.path : null,
              actaDirectorioPath:
                  type.requiresSocietyDocs ? _actaDirectorio?.path : null,
              poderesPath: type.requiresSocietyDocs ? _poderes?.path : null,
              designacionCargosPath: type.requiresSocietyDocs
                  ? _designacionCargos?.path
                  : null,
            ),
          ),
        );
  }

  Widget _buildStepContent({required bool submitting}) {
    final enabled = !submitting && !_validatingOcr;
    switch (_currentStep) {
      case 0:
        return AccountTypeStep(
          selected: _accountType,
          enabled: enabled,
          onSelected: (type) => setState(() {
            _accountType = type;
            _certificateEmissionDate = null;
          }),
        );
      case 1:
        return CommerceDataStep(
          formKey: _commerceFormKey,
          accountType: _accountType!,
          fantasyNameController: _fantasyNameController,
          emailController: _emailController,
          phoneController: _phoneController,
          addressController: _addressController,
          contactNameController: _contactNameController,
          enabled: enabled,
          latitude: _latitude,
          longitude: _longitude,
          locating: _locating,
          onSearchAddress: _searchAddressOnMap,
          onCaptureLocation: _captureLocation,
          onClearLocation: () => setState(() {
            _latitude = null;
            _longitude = null;
          }),
        );
      case 2:
        return IdentityStep(
          isSociety: _accountType == PvsAccountType.sociedades,
          dniFront: _dniFront,
          dniBack: _dniBack,
          members: _members,
          enabled: enabled,
          validating: _validatingOcr,
          onPickDniFront: _pickAndValidateDniFront,
          onPickDniBack: _pickAndValidateDniBack,
          onClearDniFront: () => setState(() => _dniFront = null),
          onClearDniBack: () => setState(() => _dniBack = null),
          onAddMember: () => setState(() => _members.add(MemberDniPick())),
          onRemoveMember: (i) => setState(() => _members.removeAt(i)),
          onPickMemberFront: _pickMemberFront,
          onPickMemberBack: _pickMemberBack,
        );
      case 3:
        return DocumentsStep(
          formKey: _documentsFormKey,
          accountType: _accountType!,
          enabled: enabled,
          validating: _validatingOcr,
          cuitNumberController: _cuitNumberController,
          iibbNumberController: _iibbNumberController,
          cuitCertificate: _cuitCertificate,
          iibbCertificate: _iibbCertificate,
          estatuto: _estatuto,
          actaDirectorio: _actaDirectorio,
          poderes: _poderes,
          designacionCargos: _designacionCargos,
          onPickCuit: _pickCuitCertificate,
          onClearCuit: () => setState(() {
            _cuitCertificate = null;
            _certificateEmissionDate = null;
          }),
          onPickIibb: _pickIibbCertificate,
          onClearIibb: () => setState(() {
            _iibbCertificate = null;
            _certificateEmissionDate = null;
          }),
          onPickEstatuto: () async {
            final f = await _pickPdfOnly();
            if (f != null) setState(() => _estatuto = f);
          },
          onClearEstatuto: () => setState(() => _estatuto = null),
          onPickActa: () async {
            final f = await _pickPdfOnly();
            if (f != null) setState(() => _actaDirectorio = f);
          },
          onClearActa: () => setState(() => _actaDirectorio = null),
          onPickPoderes: () async {
            final f = await _pickPdfOnly();
            if (f != null) setState(() => _poderes = f);
          },
          onClearPoderes: () => setState(() => _poderes = null),
          onPickDesignacion: () async {
            final f = await _pickPdfOnly();
            if (f != null) setState(() => _designacionCargos = f);
          },
          onClearDesignacion: () => setState(() => _designacionCargos = null),
        );
      case 4:
        return StorefrontStep(
          photos: _storefrontPhotos,
          maxPhotos: _maxStorefrontPhotos,
          enabled: enabled,
          onAdd: () async {
            final remaining =
                _maxStorefrontPhotos - _storefrontPhotos.length;
            if (remaining <= 0) return;
            final picked = await _pickPhotos(maxCount: remaining);
            if (picked.isEmpty || !mounted) return;
            setState(() => _storefrontPhotos.addAll(picked));
          },
          onRemove: (i) => setState(() => _storefrontPhotos.removeAt(i)),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PvsRegistrationBloc, PvsRegistrationState>(
      listenWhen: (previous, current) {
        if (current is PvsRegistrationSubmitSuccess) return true;
        if (current is PvsRegistrationAlreadySubmitted &&
            previous is PvsRegistrationSubmitSuccess) {
          return true;
        }
        if (current is PvsRegistrationReady) {
          final wasSubmitting =
              previous is PvsRegistrationReady && previous.isSubmitting;
          final nowSubmitting = current.isSubmitting;
          return previous is! PvsRegistrationReady ||
              current.submitError != previous.submitError ||
              wasSubmitting != nowSubmitting;
        }
        if (previous is PvsRegistrationReady && previous.isSubmitting) {
          return true;
        }
        return false;
      },
      listener: (context, state) async {
        if (state is PvsRegistrationReady) {
          _applyPreload(state);
          if (state.isSubmitting && !_uploadDialogVisible) {
            _uploadDialogVisible = true;
            final bloc = context.read<PvsRegistrationBloc>();
            // ignore: unawaited_futures
            showDialog<void>(
              context: context,
              barrierDismissible: false,
              useRootNavigator: false,
              builder: (_) {
                return BlocProvider.value(
                  value: bloc,
                  child: BlocBuilder<PvsRegistrationBloc, PvsRegistrationState>(
                    builder: (context, s) {
                      final progress = s is PvsRegistrationReady
                          ? s.uploadProgress
                          : 1.0;
                      return SubmissionProgressDialog(progress: progress);
                    },
                  ),
                );
              },
            ).whenComplete(() {
              _uploadDialogVisible = false;
            });
          } else if (!state.isSubmitting && _uploadDialogVisible) {
            Navigator.of(context, rootNavigator: false).pop();
          }
          final error = state.submitError;
          if (error != null) {
            _showRequiredSnack(error);
            context
                .read<PvsRegistrationBloc>()
                .add(const ClearPvsRegistrationSubmitError());
          }
        } else if (state is PvsRegistrationSubmitSuccess) {
          if (_uploadDialogVisible && context.mounted) {
            Navigator.of(context, rootNavigator: false).pop();
          }
          if (!context.mounted) return;
          await showSubmissionSentDialog(context);
        }
      },
      buildWhen: (previous, current) {
        if (current is PvsRegistrationSubmitSuccess) return false;
        // Evitar rebuild del form en cada tick de progreso.
        if (previous is PvsRegistrationReady &&
            current is PvsRegistrationReady &&
            previous.isSubmitting &&
            current.isSubmitting) {
          return false;
        }
        return true;
      },
      builder: (context, state) {
        final isPreloading = state is PvsRegistrationInitial ||
            state is PvsRegistrationPreloading;
        final alreadySubmitted = state is PvsRegistrationAlreadySubmitted
            ? state
            : null;
        final ready = state is PvsRegistrationReady ? state : null;
        final submitting = ready?.isSubmitting ?? false;
        final preloadNotice = ready?.preloadNotice;

        return Scaffold(
          backgroundColor: AppColors.cartLightBackground,
          body: SafeArea(
            child: Center(
              child: isPreloading
                  ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: AppDimensions.paddingM),
                        Text('Cargando datos...'),
                      ],
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(AppDimensions.paddingL),
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          children: [
                            const PvsRegistrationLogo(),
                            const SizedBox(height: AppDimensions.paddingL),
                            Card(
                              elevation: 4,
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppDimensions.paddingXL,
                                ),
                                child: alreadySubmitted != null
                                    ? RegistrationStatusView(
                                        registrations:
                                            alreadySubmitted.registrations,
                                        onGoHome: () =>
                                            context.go(RoutePaths.pos),
                                        onStartNew: () {
                                          _resetWizardLocalState();
                                          context
                                              .read<PvsRegistrationBloc>()
                                              .add(
                                                const StartNewPvsRegistrationRequested(),
                                              );
                                        },
                                        onDebugClear: (registration) {
                                          _resetWizardLocalState();
                                          context
                                              .read<PvsRegistrationBloc>()
                                              .add(
                                                DebugClearPvsRegistrationRequested(
                                                  registration,
                                                ),
                                              );
                                        },
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          const RegistrationFormHeader(),
                                          if (preloadNotice != null) ...[
                                            const SizedBox(
                                              height: AppDimensions.paddingM,
                                            ),
                                            RegistrationPreloadBanner(
                                              message: preloadNotice,
                                            ),
                                          ],
                                          const SizedBox(
                                            height: AppDimensions.paddingL,
                                          ),
                                          RegistrationStepIndicator(
                                            currentStep: _currentStep,
                                            totalSteps: _totalSteps,
                                          ),
                                          const SizedBox(
                                            height: AppDimensions.paddingL,
                                          ),
                                          Text(
                                            _stepTitles[_currentStep],
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          const SizedBox(
                                            height: AppDimensions.paddingXS,
                                          ),
                                          Text(
                                            _stepSubtitles[_currentStep],
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                          const SizedBox(
                                            height: AppDimensions.paddingL,
                                          ),
                                          _buildStepContent(
                                            submitting: submitting,
                                          ),
                                          const SizedBox(
                                            height: AppDimensions.paddingXL,
                                          ),
                                          RegistrationNavButtons(
                                            showBack: _currentStep > 0,
                                            isLastStep: _currentStep ==
                                                _totalSteps - 1,
                                            submitting: submitting ||
                                                _validatingOcr,
                                            onBack: _goToPreviousStep,
                                            onNext: _goToNextStep,
                                          ),
                                          if (ready?.canCancelNewRegistration ==
                                              true) ...[
                                            const SizedBox(
                                              height: AppDimensions.paddingS,
                                            ),
                                            SizedBox(
                                              height: 50,
                                              width: double.infinity,
                                              child: TextButton(
                                                onPressed: submitting ||
                                                        _validatingOcr
                                                    ? null
                                                    : () {
                                                        _resetWizardLocalState();
                                                        context
                                                            .read<
                                                                PvsRegistrationBloc>()
                                                            .add(
                                                              const CancelNewPvsRegistrationRequested(),
                                                            );
                                                      },
                                                child: const Text(
                                                  'Cancelar nueva solicitud',
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}
