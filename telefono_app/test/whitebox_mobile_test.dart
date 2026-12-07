import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:elden_telefono_app/services/weapon_poise_haptic.dart';
import 'package:elden_telefono_app/services/sqlite_incidencias_db.dart';

/// Funciones auxiliares puras para aislar y medir el Grafo de Flujo de Control (CFG)
/// y Complejidad Ciclomática de los métodos críticos auditados en la Fase 2 Whitebox.

class WhiteboxValidationModule {
  static const int maxUsernameLength = 30;
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 12;

  /// Método Crítico 1 (Validación): Validación estricta de credenciales de acceso
  /// CFG:
  /// Nodo 1 (Entrada) -> Nodo 2 (Condición: user vacío?)
  /// Si sí -> Nodo 3 (Retorna ERROR_USER_EMPTY)
  /// Si no -> Nodo 4 (Condición: user.length > 30?)
  /// Si sí -> Nodo 5 (Retorna ERROR_USER_LENGTH)
  /// Si no -> Nodo 6 (Condición: pass vacío?)
  /// Si sí -> Nodo 7 (Retorna ERROR_PASS_EMPTY)
  /// Si no -> Nodo 8 (Condición: pass.length < 8 o pass.length > 12?)
  /// Si sí -> Nodo 9 (Retorna ERROR_PASS_LENGTH)
  /// Si no -> Nodo 10 (Retorna VALID)
  ///
  /// Nodos N = 10, Aristas E = 13, Predicados P = 4
  /// Complejidad Ciclomática V(G) = E - N + 2 = 13 - 10 + 2 = 5
  static String validateLoginCredentials(String? username, String? password) {
    final cleanUser = (username ?? '').trim();
    final cleanPass = (password ?? '').trim();

    if (cleanUser.isEmpty) {
      return 'ERROR_USER_EMPTY';
    }
    if (cleanUser.length > maxUsernameLength) {
      return 'ERROR_USER_LENGTH';
    }
    if (cleanPass.isEmpty) {
      return 'ERROR_PASS_EMPTY';
    }
    if (cleanPass.length < minPasswordLength || cleanPass.length > maxPasswordLength) {
      return 'ERROR_PASS_LENGTH';
    }
    return 'VALID';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Fase 2: Pruebas Whitebox de Aplicación Móvil (telefono_app)', () {
    // -------------------------------------------------------------------------
    // MÉTODO 1: VALIDACIÓN DE CREDENCIALES (validateLoginCredentials)
    // -------------------------------------------------------------------------
    group('Método Crítico 1 (Validación) - Control Flow Coverage V(G)=5', () {
      test('Camino 1: Usuario vacío o con solo espacios (Path 1 -> 2 -> 3)', () {
        expect(WhiteboxValidationModule.validateLoginCredentials('', 'password123'), equals('ERROR_USER_EMPTY'));
        expect(WhiteboxValidationModule.validateLoginCredentials('   ', 'password123'), equals('ERROR_USER_EMPTY'));
        expect(WhiteboxValidationModule.validateLoginCredentials(null, 'password123'), equals('ERROR_USER_EMPTY'));
      });

      test('Camino 2: Usuario excede límite de 30 caracteres (Path 1 -> 2 -> 4 -> 5)', () {
        final longUser = 'usuario_super_largo_que_supera_el_limite_de_treinta_caracteres@aegis.com';
        expect(WhiteboxValidationModule.validateLoginCredentials(longUser, 'password123'), equals('ERROR_USER_LENGTH'));
      });

      test('Camino 3: Contraseña vacía (Path 1 -> 2 -> 4 -> 6 -> 7)', () {
        expect(WhiteboxValidationModule.validateLoginCredentials('admin', ''), equals('ERROR_PASS_EMPTY'));
        expect(WhiteboxValidationModule.validateLoginCredentials('admin', '   '), equals('ERROR_PASS_EMPTY'));
        expect(WhiteboxValidationModule.validateLoginCredentials('admin', null), equals('ERROR_PASS_EMPTY'));
      });

      test('Camino 4: Valores límite de contraseña (< 8 o > 12) (Path 1 -> 2 -> 4 -> 6 -> 8 -> 9)', () {
        // Límite inferior: 7 chars (inválido)
        expect(WhiteboxValidationModule.validateLoginCredentials('admin', '1234567'), equals('ERROR_PASS_LENGTH'));
        // Límite superior: 13 chars (inválido)
        expect(WhiteboxValidationModule.validateLoginCredentials('admin', '1234567890123'), equals('ERROR_PASS_LENGTH'));
      });

      test('Camino 5: Camino exitoso frontera exacta (8 y 12 chars) (Path 1 -> 2 -> 4 -> 6 -> 8 -> 10)', () {
        // Frontera exacta 8 chars (válido)
        expect(WhiteboxValidationModule.validateLoginCredentials('admin', '12345678'), equals('VALID'));
        // Frontera exacta 12 chars (válido)
        expect(WhiteboxValidationModule.validateLoginCredentials('admin', '123456789012'), equals('VALID'));
      });
    });

    // -------------------------------------------------------------------------
    // MÉTODO 2: CÁLCULO DE PROCESAMIENTO HÁPTICO (WeaponPoiseHaptic)
    // -------------------------------------------------------------------------
    group('Método Crítico 2 (Cálculo / Negocio) - WeaponPoiseHaptic V(G)=4', () {
      test('Camino 1: Armas ligeras (peso <= 5.0 kg)', () {
        expect(WeaponPoiseHaptic.getTier(3.0), equals(WeaponPoiseTier.light));
        expect(WeaponPoiseHaptic.getPulseCount(3.0), equals(1));
        expect(WeaponPoiseHaptic.getTierLabel(3.0), contains('Ligera / Ágil'));
      });

      test('Camino 2: Armas medias (5.0 < peso <= 12.0 kg)', () {
        expect(WeaponPoiseHaptic.getTier(5.1), equals(WeaponPoiseTier.medium));
        expect(WeaponPoiseHaptic.getTier(12.0), equals(WeaponPoiseTier.medium));
        expect(WeaponPoiseHaptic.getPulseCount(9.0), equals(2));
        expect(WeaponPoiseHaptic.getTierLabel(9.0), contains('Media / Equilibrada'));
      });

      test('Camino 3: Armas pesadas / colosales (peso > 12.0 kg)', () {
        expect(WeaponPoiseHaptic.getTier(12.1), equals(WeaponPoiseTier.heavy));
        expect(WeaponPoiseHaptic.getTier(23.0), equals(WeaponPoiseTier.heavy));
        expect(WeaponPoiseHaptic.getPulseCount(23.0), equals(4));
        expect(WeaponPoiseHaptic.getTierLabel(23.0), contains('Colosal / Pesada'));
      });

      test('Manejo de excepciones y valores límite en parseWeight', () {
        expect(WeaponPoiseHaptic.parseWeight(null), equals(5.0)); // Fallback seguro
        expect(WeaponPoiseHaptic.parseWeight('invalido_xyz'), equals(5.0));
        expect(WeaponPoiseHaptic.parseWeight('23.5'), equals(23.5));
        expect(WeaponPoiseHaptic.parseWeight('9,5'), equals(9.5)); // Manejo de coma decimal
      });
    });

    // -------------------------------------------------------------------------
    // MÉTODO 3: COMUNICACIÓN Y PERSISTENCIA (SqliteIncidenciasDb)
    // -------------------------------------------------------------------------
    group('Método Crítico 3 (Persistencia / DB) - SqliteIncidenciasDb V(G)=3', () {
      final db = SqliteIncidenciasDb.instance;

      setUp(() async {
        await db.clearCache();
      });

      test('Camino 1: Almacenamiento offline con bandera pending_create', () async {
        await db.saveOfflineIncidencia({
          'id': 'INC-WB-01',
          'titulo': 'Falla en nodo Bluetooth',
          'descripcion': 'Lecturas erráticas de RSSI',
          'prioridad': 'Media',
          'usuario_email': 'tecnico@empresa.com'
        });

        final pending = await db.getPendingOfflineIncidencias();
        expect(pending.length, equals(1));
        expect(pending.first['sync_status'], equals('pending_create'));
      });

      test('Camino 2: Reconciliación atómica y actualización de versión', () async {
        await db.saveOfflineIncidencia({
          'id': 'INC-WB-02',
          'titulo': 'Batería baja',
          'descripcion': 'Descarga acelerada',
          'usuario_email': 'tecnico@empresa.com'
        });

        await db.markAsSynced('INC-WB-02', 2);
        final pending = await db.getPendingOfflineIncidencias();
        expect(pending.isEmpty, isTrue);

        final cached = await db.getCachedIncidencias(isAdmin: true);
        expect(cached.first['version'], equals(2));
        expect(cached.first['sync_status'], equals('synced'));
      });

      test('Camino 3: Eliminación segura de registro en SQLite', () async {
        await db.cacheIncidencias([
          {
            'id': 'INC-WB-03',
            'titulo': 'Error temporal',
            'descripcion': 'Resuelto',
            'usuario_email': 'admin@aegis.com',
            'version': 1
          }
        ]);

        await db.deleteCachedIncidencia('INC-WB-03');
        final afterDelete = await db.getCachedIncidencias(isAdmin: true);
        expect(afterDelete.isEmpty, isTrue);
      });
    });
  });
}

