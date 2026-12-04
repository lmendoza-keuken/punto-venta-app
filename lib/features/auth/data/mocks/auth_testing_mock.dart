import 'package:punto_venta_app/features/auth/data/models/user_model.dart';
import 'package:punto_venta_app/features/auth/domain/entities/user.dart';
import 'package:punto_venta_app/features/pos/data/models/cash_register_status_model.dart';

// =============================================================================
// TEMP MOCK — Auth testing (login email/password + cajero + caja).
// Solo útil en debug; en release/profile dejar [kAuthMockEnabled] en false.
// =============================================================================

/// Master switch: credenciales y responses mock de auth.
/// También muestra email/password en el login principal y mockea caja.
const bool kAuthMockEnabled = true;

// --- Login principal (cuenta Google/email → empresas) -----------------------

const String kAuthMockEmail = 'qa.pos@testing.com';
const String kAuthMockPassword = 'Test123';

/// Empresa mock — shape de [Company.toMap].
const int kAuthMockCompanyId = 999;
const String kAuthMockCompanyName = 'Empresa QA';
const String kAuthMockCompanyBaseUrl = 'https://pdv-mock.keuken.test/';
const int kAuthMockListPriceId = 1;

// --- Login cajero (POST users/login-cashier) --------------------------------

const String kAuthMockCashierId = '999';
const String kAuthMockCashierPassword = '1234';
const String kAuthMockCashierName = 'Cajero Mock';
const String kAuthMockCashierRole = 'CAJ';
const String kAuthMockCashierToken = 'mock-cashier-token-qa';
const String kAuthMockCashierPhone = '';

/// Si es `false`, el POS del cajero mock abre en catálogo (sin modo barras).
const bool kAuthMockBarcodeSearchEnabled = false;

// --- Sesión QA (solo cajero mock: catálogo + caja) --------------------------

/// Activa catálogo/caja mock solo mientras el cajero QA está logueado.
bool _authMockQaSessionActive = false;

bool get isAuthMockQaSessionActive =>
    kAuthMockEnabled && _authMockQaSessionActive;

void activateAuthMockQaSession() {
  if (!kAuthMockEnabled) return;
  _authMockQaSessionActive = true;
}

void clearAuthMockQaSession() {
  _authMockQaSessionActive = false;
  resetAuthMockCashRegisterStatus();
}

// --- Caja (GET/PUT cash-account/) -------------------------------------------

/// Estado en memoria de la caja mock (`OPEN` / `CLOSED`).
String _authMockCashRegisterStatus = 'CLOSED';

String get kAuthMockCashRegisterStatus => _authMockCashRegisterStatus;

void resetAuthMockCashRegisterStatus() {
  _authMockCashRegisterStatus = 'CLOSED';
}

// --- Match helpers ----------------------------------------------------------

bool matchesAuthMockEmailLogin({
  required String email,
  String? password,
}) {
  if (!kAuthMockEnabled) return false;
  if (email.trim().toLowerCase() != kAuthMockEmail.toLowerCase()) {
    return false;
  }
  if (password != null && password != kAuthMockPassword) {
    return false;
  }
  return true;
}

bool matchesAuthMockCashierLogin({
  required String userId,
  required String password,
}) {
  if (!kAuthMockEnabled) return false;
  return userId.trim() == kAuthMockCashierId &&
      password == kAuthMockCashierPassword;
}

bool isAuthMockCashierUser(User? user) {
  if (!kAuthMockEnabled || user == null) return false;
  return user.id.trim() == kAuthMockCashierId;
}

// --- Response maps (mismos shapes que usan repo / datasource) ---------------

/// Una empresa en `companies[]` — igual a [Company.toMap].
Map<String, dynamic> kAuthMockCompanyMap() => {
      'id': kAuthMockCompanyId,
      'name': kAuthMockCompanyName,
      'baseUrl': kAuthMockCompanyBaseUrl,
      'listPriceId': kAuthMockListPriceId,
    };

/// URLs de licencia PDV (mismo consumo que `getEnterpriseLicenseBaseUrls`).
List<String> kAuthMockEnterpriseLicenseBaseUrls() => [
      kAuthMockCompanyBaseUrl,
    ];

/// Response de [AuthRepository.loginWithEmail] / loginWithGoogle.
Map<String, dynamic> kAuthMockEmailLoginResponse({
  String? email,
  bool autoSelected = true,
}) {
  final companies = [kAuthMockCompanyMap()];
  return {
    'email': email ?? kAuthMockEmail,
    'companies': companies,
    'autoSelected': autoSelected && companies.length == 1,
  };
}

/// User payload de `POST users/login-cashier` (`response['user']`).
/// Keys alineadas a lo que parsea [AuthRepositoryImpl.authenticateUser] /
/// [UserModel.fromApiJson]: `id`, `name`, `password`, `role`, `is_active`,
/// `phone_number`.
Map<String, dynamic> kAuthMockCashierUserJson() => {
      'id': kAuthMockCashierId,
      'name': kAuthMockCashierName,
      'password': kAuthMockCashierPassword,
      'role': kAuthMockCashierRole,
      'is_active': 'S',
      'phone_number': kAuthMockCashierPhone,
    };

/// Response reducida que arma [UserApiDataSource.authenticateUser]
/// (`token` + `user`).
Map<String, dynamic> kAuthMockCashierLoginResponse() => {
      'token': kAuthMockCashierToken,
      'user': kAuthMockCashierUserJson(),
    };

/// Response de [AuthRepository.selectCompany] para el flujo mock.
Map<String, dynamic> kAuthMockSelectCompanyResponse({
  String? email,
}) =>
    {
      'email': email ?? kAuthMockEmail,
      'companyId': kAuthMockCompanyId,
      'companyName': kAuthMockCompanyName,
      'listPriceId': kAuthMockListPriceId,
    };

/// Shape de [CashRegisterStatusModel] / `GET|PUT cash-account/`.
Map<String, dynamic> kAuthMockCashRegisterStatusJson([String? status]) => {
      'status': status ?? _authMockCashRegisterStatus,
    };

CashRegisterStatusModel kAuthMockCashRegisterStatusModel([String? status]) =>
    CashRegisterStatusModel.fromJson(
      kAuthMockCashRegisterStatusJson(status),
    );

// --- Lectura mockeada (null si no matchea / flag off) -----------------------

/// Si email(+password) coinciden con el mock, devuelve el map de
/// login-with-email; si no, `null` (seguir flujo real).
Map<String, dynamic>? tryReadMockEmailLoginResponse({
  required String email,
  String? password,
}) {
  if (!matchesAuthMockEmailLogin(email: email, password: password)) {
    return null;
  }
  return kAuthMockEmailLoginResponse(email: email.trim());
}

/// Si usuario/contraseña de cajero coinciden, devuelve el map de
/// `authenticateUser`; si no, `null`.
Map<String, dynamic>? tryReadMockCashierLoginResponse({
  required String userId,
  required String password,
}) {
  if (!matchesAuthMockCashierLogin(userId: userId, password: password)) {
    return null;
  }
  return kAuthMockCashierLoginResponse();
}

/// Empresa mock tipada como [Company.toMap] list, o `null`.
List<Map<String, dynamic>>? tryReadMockCompaniesForEmail(String email) {
  if (!matchesAuthMockEmailLogin(email: email)) return null;
  return [kAuthMockCompanyMap()];
}

UserModel kAuthMockCashierUserModel() {
  final json = kAuthMockCashierUserJson();
  return UserModel.fromApiJson(json, kAuthMockEmail, kAuthMockCompanyId);
}

User kAuthMockCashierUserEntity() => kAuthMockCashierUserModel().toEntity();

/// Estado actual de caja mock, o `null` fuera de sesión QA.
CashRegisterStatusModel? tryReadMockCashRegisterStatus() {
  if (!isAuthMockQaSessionActive) return null;
  return kAuthMockCashRegisterStatusModel();
}

/// Actualiza la caja mock (`OPEN` / `CLOSED`) y devuelve el model,
/// o `null` fuera de sesión QA.
CashRegisterStatusModel? tryUpdateMockCashRegisterStatus(String status) {
  if (!isAuthMockQaSessionActive) return null;
  _authMockCashRegisterStatus = status.toUpperCase();
  return kAuthMockCashRegisterStatusModel();
}
