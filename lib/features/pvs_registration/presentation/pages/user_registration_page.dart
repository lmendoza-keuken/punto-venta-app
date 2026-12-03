import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/fiscal_issuer_data_repository.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/business_name_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/certificates_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/local_photos_step.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/photo_source_sheet.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/pvs_registration_logo.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_form_header.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_nav_buttons.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_preload_banner.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_step_indicator.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/submission_sent_dialog.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

/// Alta usuario PVS: razón social, fotos, ingresos brutos y certificado CUIT.
class UserRegistrationPage extends StatefulWidget {
  const UserRegistrationPage({super.key});

  @override
  State<UserRegistrationPage> createState() => _UserRegistrationPageState();
}

class _UserRegistrationPageState extends State<UserRegistrationPage> {
  static const int _maxPhotos = 3;
  static const int _totalSteps = 3;

  final _businessNameFormKey = GlobalKey<FormState>();
  final _certificatesFormKey = GlobalKey<FormState>();

  final _businessNameController = TextEditingController();
  final _ingresosBrutosNumberController = TextEditingController();
  final _cuitNumberController = TextEditingController();

  final List<PickedLocalFile> _localPhotos = [];
  PickedLocalFile? _ingresosBrutosCertificate;
  PickedLocalFile? _cuitCertificate;

  int _currentStep = 0;
  bool _submitting = false;
  bool _preloading = true;
  String? _preloadNotice;

  static const _stepTitles = [
    'Razón social',
    'Fotos del local',
    'Certificados',
  ];

  static const _stepSubtitles = [
    'Ingresá la razón social',
    'Agregá hasta 3 fotos del local',
    'Ingresos brutos y CUIT',
  ];

  @override
  void initState() {
    super.initState();
    _preloadFiscalData();
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _ingresosBrutosNumberController.dispose();
    _cuitNumberController.dispose();
    super.dispose();
  }

  /// Misma fuente que el ticket en blanco (`GET configuration/fiscal-data`).
  Future<void> _preloadFiscalData() async {
    setState(() {
      _preloading = true;
      _preloadNotice = null;
    });

    try {
      final fiscalData =
          await di.sl<FiscalIssuerDataRepository>().getFiscalIssuerData();
      if (!mounted) return;

      _businessNameController.text = fiscalData.fiscalName?.trim() ?? '';
      _ingresosBrutosNumberController.text = fiscalData.iibbCuit?.trim() ?? '';
      _cuitNumberController.text = fiscalData.cuit?.trim() ?? '';

      setState(() => _preloading = false);
    } catch (_) {
      AppLogger.info(
        'Sin datos fiscales para precarga en alta PVS; completar manualmente',
      );
      if (!mounted) return;
      setState(() {
        _preloading = false;
        _preloadNotice =
            'No hay datos para precarga. Completá los campos manualmente.';
      });
    }
  }

  Future<void> _onAddPhotoPressed() async {
    if (_localPhotos.length >= _maxPhotos) return;

    final choice = await showPhotoSourceSheet(context);
    if (!mounted || choice == null) return;

    switch (choice) {
      case PhotoSource.camera:
        await _takePhoto();
      case PhotoSource.gallery:
        await _pickPhotosFromGallery();
    }
  }

  Future<void> _takePhoto() async {
    if (_localPhotos.length >= _maxPhotos) return;

    try {
      final xFile = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (!mounted || xFile == null) return;

      final size = await File(xFile.path).length();
      setState(() {
        _localPhotos.add(PickedLocalFile.fromXFile(xFile, size: size));
      });
    } catch (_) {
      if (!mounted) return;
      final isDesktop = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.linux ||
              defaultTargetPlatform == TargetPlatform.macOS);
      _showRequiredSnack(
        isDesktop
            ? 'La cámara no está disponible en este dispositivo. Usá “Cargar desde galería”.'
            : 'No se pudo abrir la cámara',
      );
    }
  }

  Future<void> _pickPhotosFromGallery() async {
    if (_localPhotos.length >= _maxPhotos) return;

    final files = await FilePicker.pickFiles(type: FileType.image);
    if (!mounted || files.isEmpty) return;

    setState(() {
      for (final file in files) {
        if (_localPhotos.length >= _maxPhotos) break;
        _localPhotos.add(PickedLocalFile.fromPlatformFile(file));
      }
    });
  }

  void _removePhoto(int index) {
    setState(() => _localPhotos.removeAt(index));
  }

  Future<PickedLocalFile?> _pickPdf() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (!mounted || file == null) return null;
    return PickedLocalFile.fromPlatformFile(file);
  }

  Future<void> _pickIngresosBrutosCertificate() async {
    final file = await _pickPdf();
    if (file == null) return;
    setState(() => _ingresosBrutosCertificate = file);
  }

  void _clearIngresosBrutosCertificate() {
    setState(() => _ingresosBrutosCertificate = null);
  }

  Future<void> _pickCuitCertificate() async {
    final file = await _pickPdf();
    if (file == null) return;
    setState(() => _cuitCertificate = file);
  }

  void _clearCuitCertificate() {
    setState(() => _cuitCertificate = null);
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

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _businessNameFormKey.currentState?.validate() ?? false;
      case 1:
        if (_localPhotos.isEmpty) {
          _showRequiredSnack('Agregá al menos una foto del local');
          return false;
        }
        return true;
      case 2:
        final numbersOk =
            _certificatesFormKey.currentState?.validate() ?? false;
        if (!numbersOk) return false;
        if (_ingresosBrutosCertificate == null) {
          _showRequiredSnack(
            'Adjuntá el PDF del certificado de ingresos brutos',
          );
          return false;
        }
        if (_cuitCertificate == null) {
          _showRequiredSnack('Adjuntá el PDF del certificado CUIT');
          return false;
        }
        return true;
      default:
        return false;
    }
  }

  Future<void> _goToNextStep() async {
    if (!_validateCurrentStep()) return;

    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      return;
    }

    setState(() => _submitting = true);

    // Por ahora solo colectamos los datos.
    // El envío / upload se cableará cuando exista el endpoint.
    if (!mounted) return;
    setState(() => _submitting = false);
    await showSubmissionSentDialog(context);
  }

  void _goToPreviousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return BusinessNameStep(
          formKey: _businessNameFormKey,
          controller: _businessNameController,
          enabled: !_submitting,
          onSubmitted: _goToNextStep,
        );
      case 1:
        return LocalPhotosStep(
          photos: _localPhotos,
          maxPhotos: _maxPhotos,
          enabled: !_submitting,
          onAdd: _onAddPhotoPressed,
          onRemove: _removePhoto,
        );
      case 2:
        return CertificatesStep(
          formKey: _certificatesFormKey,
          ingresosBrutosController: _ingresosBrutosNumberController,
          cuitController: _cuitNumberController,
          ingresosBrutosCertificate: _ingresosBrutosCertificate,
          cuitCertificate: _cuitCertificate,
          enabled: !_submitting,
          onPickIngresosBrutos: _pickIngresosBrutosCertificate,
          onClearIngresosBrutos: _clearIngresosBrutosCertificate,
          onPickCuit: _pickCuitCertificate,
          onClearCuit: _clearCuitCertificate,
          onSubmit: _goToNextStep,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cartLightBackground,
      body: SafeArea(
        child: Center(
          child: _preloading
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: AppDimensions.paddingM),
                    Text('Cargando datos fiscales...'),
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
                            padding:
                                const EdgeInsets.all(AppDimensions.paddingXL),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const RegistrationFormHeader(),
                                if (_preloadNotice != null) ...[
                                  const SizedBox(
                                    height: AppDimensions.paddingM,
                                  ),
                                  RegistrationPreloadBanner(
                                    message: _preloadNotice!,
                                  ),
                                ],
                                const SizedBox(height: AppDimensions.paddingL),
                                RegistrationStepIndicator(
                                  currentStep: _currentStep,
                                  totalSteps: _totalSteps,
                                ),
                                const SizedBox(height: AppDimensions.paddingL),
                                Text(
                                  _stepTitles[_currentStep],
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w600),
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
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                                const SizedBox(height: AppDimensions.paddingL),
                                _buildStepContent(),
                                const SizedBox(
                                  height: AppDimensions.paddingXL,
                                ),
                                RegistrationNavButtons(
                                  showBack: _currentStep > 0,
                                  isLastStep:
                                      _currentStep == _totalSteps - 1,
                                  submitting: _submitting,
                                  onBack: _goToPreviousStep,
                                  onNext: _goToNextStep,
                                ),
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
  }
}
