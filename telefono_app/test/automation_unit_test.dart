import 'package:flutter_test/flutter_test.dart';
import 'package:elden_telefono_app/services/weapon_poise_haptic.dart';

/// Lógica de validación de negocio desacoplada para automatización de pruebas
class AuthBusinessLogic {
  static const int maxUsernameLength = 30;
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 12;

  /// Valida credenciales de acceso conforme a los estándares de la Práctica 11/13
  static String validateCredentials(String? username, String? password) {
    if (username == null || username.trim().isEmpty) {
      return 'ERROR_USER_EMPTY';
    }
    final cleanUser = username.trim();
    if (cleanUser.length > maxUsernameLength) {
      return 'ERROR_USER_LENGTH';
    }
    if (password == null || password.trim().isEmpty) {
      return 'ERROR_PASS_EMPTY';
    }
    final cleanPass = password.trim();
    if (cleanPass.length < minPasswordLength || cleanPass.length > maxPasswordLength) {
      return 'ERROR_PASS_LENGTH';
    }
    return 'VALID';
  }

  /// Calcula el daño base escalado determinista
  static int calculateBaseDamage(int rareza, double peso) {
    if (rareza < 1 || rareza > 5) {
      throw ArgumentError('Rareza fuera de rango (debe ser entre 1 y 5)');
    }
    if (peso <= 0) {
      throw ArgumentError('El peso debe ser mayor a 0');
    }
    return 80 + (rareza * 10) + (peso * 2.5).round();
  }
}

void main() {
  group('PRÁCTICAS 13 Y 14 - Fase 2: Automatización de Pruebas Unitarias', () {
    // 1. Entrada válida
    test('UT-01: Entrada válida - Credenciales dentro de límites estándar', () {
      final result = AuthBusinessLogic.validateCredentials('tarnished_hero', 'EldenRing24!');
      expect(result, equals('VALID'));

      final damage = AuthBusinessLogic.calculateBaseDamage(3, 8.5);
      expect(damage, equals(80 + 30 + 21)); // 131
    });

    // 2. Entrada vacía o nula
    test('UT-02: Entrada vacía o nula - Rechazo inmediato sin excepciones de puntero', () {
      expect(AuthBusinessLogic.validateCredentials(null, 'Pass12345'), equals('ERROR_USER_EMPTY'));
      expect(AuthBusinessLogic.validateCredentials('', 'Pass12345'), equals('ERROR_USER_EMPTY'));
      expect(AuthBusinessLogic.validateCredentials('   ', 'Pass12345'), equals('ERROR_USER_EMPTY'));
      expect(AuthBusinessLogic.validateCredentials('valid_user', null), equals('ERROR_PASS_EMPTY'));
      expect(AuthBusinessLogic.validateCredentials('valid_user', ''), equals('ERROR_PASS_EMPTY'));
      expect(AuthBusinessLogic.validateCredentials('valid_user', '   '), equals('ERROR_PASS_EMPTY'));
    });

    // 3. Valores fuera de rango
    test('UT-03: Valores fuera de rango - Longitud de usuario y contraseña excedida o insuficiente', () {
      final excessiveUser = 'a' * 31;
      expect(AuthBusinessLogic.validateCredentials(excessiveUser, 'Pass12345'), equals('ERROR_USER_LENGTH'));

      final shortPass = 'Pass12'; // 6 caracteres (< 8)
      expect(AuthBusinessLogic.validateCredentials('valid_user', shortPass), equals('ERROR_PASS_LENGTH'));

      final longPass = 'Pass1234567890!'; // 15 caracteres (> 12)
      expect(AuthBusinessLogic.validateCredentials('valid_user', longPass), equals('ERROR_PASS_LENGTH'));
    });

    // 4. Resultado esperado (Valores límite y categorías hápticas)
    test('UT-04: Resultado esperado - Categorización de impacto sensorial WeaponPoiseHaptic', () {
      // Límites exactos
      expect(WeaponPoiseHaptic.getTier(5.0), equals(WeaponPoiseTier.light));
      expect(WeaponPoiseHaptic.getTier(5.1), equals(WeaponPoiseTier.medium));
      expect(WeaponPoiseHaptic.getTier(12.0), equals(WeaponPoiseTier.medium));
      expect(WeaponPoiseHaptic.getTier(12.1), equals(WeaponPoiseTier.heavy));
      expect(WeaponPoiseHaptic.getTier(23.0), equals(WeaponPoiseTier.heavy));
    });

    // 5. Manejo de excepciones
    test('UT-05: Manejo de excepciones - Argumentos inválidos y fallback determinista', () {
      // ArgumentError en cálculo de daño
      expect(() => AuthBusinessLogic.calculateBaseDamage(0, 5.0), throwsArgumentError);
      expect(() => AuthBusinessLogic.calculateBaseDamage(6, 5.0), throwsArgumentError);
      expect(() => AuthBusinessLogic.calculateBaseDamage(2, -1.0), throwsArgumentError);

      // Fallback seguro en parseWeight ante texto no numérico o nulo
      expect(WeaponPoiseHaptic.parseWeight(null), equals(5.0));
      expect(WeaponPoiseHaptic.parseWeight('NoEsUnNumero'), equals(5.0));
      expect(WeaponPoiseHaptic.parseWeight('18.5'), equals(18.5));
      expect(WeaponPoiseHaptic.parseWeight('18,5'), equals(18.5)); // Manejo de coma decimal
    });
  });
}
