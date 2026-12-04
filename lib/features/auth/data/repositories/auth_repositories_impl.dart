import 'package:punto_venta_app/core/config/api_config.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/auth/data/datasources/auth_local_datasources.dart';
import 'package:punto_venta_app/features/auth/data/datasources/google_auth_datasource.dart';
import 'package:punto_venta_app/features/auth/data/datasources/firestore_user_datasource.dart';
import 'package:punto_venta_app/features/auth/data/datasources/user_api_datasource.dart';
import 'package:punto_venta_app/features/auth/data/mocks/auth_testing_mock.dart';
import 'package:punto_venta_app/features/pos/data/datasources/mercado_pago_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/price_list_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/repositories/product_images_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/product_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/pvs_repository.dart';
import 'package:punto_venta_app/features/auth/data/models/enterprise_model.dart';
import 'package:punto_venta_app/features/auth/data/models/user_model.dart';
import 'package:punto_venta_app/features/auth/domain/entities/user.dart';
import 'package:punto_venta_app/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource localDataSource;
  final GoogleAuthDataSource googleAuthDataSource;
  final FirestoreUserDataSource firestoreUserDataSource;
  final UserApiDataSource userApiDataSource;
  final PriceListLocalDataSource priceListLocalDataSource;
  final ProductImagesRepository productImagesRepository;
  final ProductRepository productRepository;
  final MercadoPagoLocalDataSource mercadoPagoLocalDataSource;
  final PvsRepository pvsRepository;

  AuthRepositoryImpl({
    required this.localDataSource,
    required this.googleAuthDataSource,
    required this.firestoreUserDataSource,
    required this.userApiDataSource,
    required this.priceListLocalDataSource,
    required this.productImagesRepository,
    required this.productRepository,
    required this.mercadoPagoLocalDataSource,
    required this.pvsRepository,
  });

  @override
  Future<Map<String, dynamic>> loginWithGoogle() async {
    AppLogger.info('AuthRepository.loginWithGoogle inicio');
    final googleEmail = await googleAuthDataSource.signInWithGoogle();

    if (googleEmail == null) {
      throw Exception('Inicio de sesión cancelado');
    }

    if (googleEmail.isEmpty) {
      throw Exception('No se pudo obtener el email del usuario');
    }

    try {
      final companies =
          await firestoreUserDataSource.getCompaniesByEmail(googleEmail);

      if (companies.isEmpty) {
        await googleAuthDataSource.signOut();
        throw Exception(
            'No hay empresas vinculadas a este correo. Por favor contacta al administrador.');
      }

      AppLogger.info(
        'loginWithGoogle OK empresas=${companies.length} autoSelect=${companies.length == 1}',
      );
      return {
        'email': googleEmail,
        'companies': companies.map((c) => c.toMap()).toList(),
        'autoSelected': companies.length == 1,
      };
    } catch (e, stackTrace) {
      AppLogger.error('loginWithGoogle falló después de OAuth', e, stackTrace);
      await googleAuthDataSource.signOut();
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> loginWithEmail(
    String email, {
    String? password,
  }) async {
    if (email.isEmpty) {
      throw Exception('El email no puede estar vacío');
    }

    if (kAuthMockEnabled &&
        email.trim().toLowerCase() == kAuthMockEmail.toLowerCase()) {
      final mock = tryReadMockEmailLoginResponse(
        email: email,
        password: password,
      );
      if (mock == null) {
        throw Exception('Credenciales inválidas');
      }
      AppLogger.info('AuthRepository.loginWithEmail MOCK email=$email');
      return mock;
    }

    try {
      final companies =
          await firestoreUserDataSource.getCompaniesByEmail(email);

      if (companies.isEmpty) {
        throw Exception(
            'No hay empresas vinculadas a este correo. Por favor contacta al administrador.');
      }

      return {
        'email': email,
        'companies': companies.map((c) => c.toMap()).toList(),
        'autoSelected': companies.length == 1,
      };
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> refreshCompaniesForCachedEmail() async {
    final email = await localDataSource.getCachedEmail();

    if (email == null || email.isEmpty) {
      throw Exception(
          'No hay una sesión de empresa activa. Inicia sesión con Google nuevamente.');
    }

    final companies =
        await firestoreUserDataSource.getCompaniesByEmail(email);

    if (companies.isEmpty) {
      throw Exception(
          'No hay empresas vinculadas a este correo. Por favor contacta al administrador.');
    }

    AppLogger.info(
      'refreshCompaniesForCachedEmail email=$email empresas=${companies.length}',
    );

    return {
      'email': email,
      'companies': companies.map((c) => c.toMap()).toList(),
      'autoSelected': companies.length == 1,
    };
  }

  @override
  Future<Map<String, dynamic>> selectCompany(
      String email, int companyId) async {
    if (matchesAuthMockEmailLogin(email: email) &&
        companyId == kAuthMockCompanyId) {
      AppLogger.info(
        'selectCompany MOCK email=$email companyId=$companyId',
      );
      final urls = kAuthMockEnterpriseLicenseBaseUrls();
      ApiConfig.updateCompanyConfig(kAuthMockCompanyId.toString(), urls);

      final enterpriseModel = EnterpriseModel(
        id: kAuthMockCompanyId,
        name: kAuthMockCompanyName,
        baseUrl: ApiConfig.activeBaseUrl,
        baseUrls: List<String>.from(ApiConfig.baseUrls),
        listPriceId: kAuthMockListPriceId,
      );

      await localDataSource.cacheEnterprise(enterpriseModel);
      await localDataSource.cacheEmail(email);
      await priceListLocalDataSource.savePriceList(kAuthMockListPriceId);
      productImagesRepository
          .prefetchProductImages(enterpriseModel.id.toString());

      return kAuthMockSelectCompanyResponse(email: email);
    }

    final companies = await firestoreUserDataSource.getCompaniesByEmail(email);

    final selectedCompany = companies.firstWhere(
      (c) => c.id.toString() == companyId.toString(),
      orElse: () => throw Exception('Empresa no encontrada'),
    );

    AppLogger.info(
      'selectCompany email=$email companyId=$companyId name=${selectedCompany.name}',
    );
    // Obtener PdvBaseUrls desde enterprisesLicense
    final pdvUrls = await firestoreUserDataSource
        .getEnterpriseLicenseBaseUrls(selectedCompany.id);
    final urls = pdvUrls.isNotEmpty
        ? pdvUrls
        : [
            if (selectedCompany.baseUrl != null &&
                selectedCompany.baseUrl!.trim().isNotEmpty)
              selectedCompany.baseUrl!.trim(),
          ];
    AppLogger.info(
        'selectCompany pdvUrls=$pdvUrls companyBaseUrl=${selectedCompany.baseUrl}');

    ApiConfig.updateCompanyConfig(
      selectedCompany.id.toString(),
      urls,
    );

    final enterpriseModel = EnterpriseModel(
      id: selectedCompany.id,
      name: selectedCompany.name,
      baseUrl: ApiConfig.activeBaseUrl,
      baseUrls: List<String>.from(ApiConfig.baseUrls),
      listPriceId: selectedCompany.listPriceId,
    );

    await localDataSource.cacheEnterprise(enterpriseModel);
    await localDataSource.cacheEmail(email);
    await priceListLocalDataSource.savePriceList(1);
    // await priceListLocalDataSource
    //     .savePriceList(selectedCompany.listPriceId ?? 0);

    // Precarga ProductLinks.json mientras el cajero ingresa credenciales.
    productImagesRepository
        .prefetchProductImages(enterpriseModel.id.toString());

    return {
      'email': email,
      'companyId': companyId,
      'companyName': selectedCompany.name,
      'listPriceId': 1,
      // 'listPriceId': selectedCompany.listPriceId,
    };
  }

  @override
  Future<User> authenticateUser(
    String userId,
    String password,
  ) async {
    final authData =
        await userApiDataSource.authenticateUser(userId, password);

    final token = authData['token'] as String;
    final userData = authData['user'] as Map<String, dynamic>;

    final user = User(
      id: userData['id']?.toString() ?? '',
      name: userData['name']?.toString() ?? '',
      password: userData['password']?.toString() ?? '',
      tipo: userData['role']?.toString() ?? '',
      isActive: userData['is_active']?.toString(),
      phoneNumber: userData['phone_number']?.toString(),
    );

    final userModel = UserModel.fromEntity(user);

    await localDataSource.cacheUser(userModel);
    await localDataSource.cacheToken(token);

    _syncAuthMockQaSession(user);

    // Refuerzo: si el prefetch al elegir empresa no terminó, sigue en background.
    final enterprise = await localDataSource.getCachedEnterprise();
    if (enterprise != null) {
      productImagesRepository.prefetchProductImages(enterprise.id.toString());
    }

    return user;
  }

  void _syncAuthMockQaSession(User user) {
    final wasQaSession = isAuthMockQaSessionActive;
    if (isAuthMockCashierUser(user)) {
      activateAuthMockQaSession();
      // Evita reutilizar catálogo real en cache al entrar como QA.
      productRepository.clearCache();
      AppLogger.info('AuthRepository: sesión mock QA activa (catálogo mock)');
      return;
    }

    clearAuthMockQaSession();
    if (wasQaSession) {
      // Evita quedarse con productos mock al cambiar a otro cajero.
      productRepository.clearCache();
      AppLogger.info('AuthRepository: sesión mock QA limpiada');
    }
  }

  @override
  Future<void> logout() async {
    await googleAuthDataSource.signOut();
    await localDataSource.logout();
    await localDataSource.clearEnterprise();
    await localDataSource.clearEmail();
    await priceListLocalDataSource.clearPriceList();
    productImagesRepository.clearCache();
    productRepository.clearCache();
    await mercadoPagoLocalDataSource.clear();
    await pvsRepository.clearCachedCredentials();
    ApiConfig.resetCompanyId();
    clearAuthMockQaSession();
  }

  @override
  Future<void> changeCashier() async {
    await localDataSource.logout();
    await mercadoPagoLocalDataSource.clear();
    await pvsRepository.clearCachedCredentials();
    productRepository.clearCache();
    clearAuthMockQaSession();
  }

  @override
  Future<User?> getCurrentUser() async {
    final userModel = await localDataSource.getCachedUser();
    return userModel?.toEntity();
  }

  @override
  Future<bool> isLoggedIn() async {
    final user = await localDataSource.getCachedUser();
    return user != null;
  }
}
