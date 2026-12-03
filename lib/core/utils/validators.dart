class Validators {
  static String? validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es requerido';
    }
    return null;
  }

  static String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El usuario es requerido';
    }
    if (value.length < 3) {
      return 'El usuario debe tener al menos 3 caracteres';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La contraseña es requerida';
    }
    if (value.length < 4) {
      return 'La contraseña debe tener al menos 4 caracteres';
    }
    return null;
  }

  /// Valida dígito verificador de CUIT/CUIL argentino.
  static bool isValidCuit(String cuit) {
    final limpio = cuit.replaceAll(RegExp(r'[^0-9]'), '');
    if (limpio.length != 11) return false;

    const pesos = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2];
    var suma = 0;
    for (var i = 0; i < 10; i++) {
      suma += int.parse(limpio[i]) * pesos[i];
    }

    final resto = suma % 11;
    final verificador = resto == 0 ? 0 : (resto == 1 ? 9 : 11 - resto);

    return verificador == int.parse(limpio[10]);
  }

  static String? validateCuit(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) {
      return 'Ingresá el número de CUIT';
    }
    if (!isValidCuit(raw)) {
      return 'CUIT inválido';
    }
    return null;
  }
}
