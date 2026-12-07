import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:elden_telefono_app/services/sqlite_incidencias_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Práctica 9: SQLite Local - Almacenamiento, Offline y Concurrencia', () {
    final db = SqliteIncidenciasDb.instance;

    setUp(() async {
      await db.clearCache();
    });

    test('Guarda y recupera lote de incidencias descargadas desde Neon Cloud', () async {
      final neonDocs = [
        {
          'id': 'INC-101',
          'titulo': 'Fallo BLE',
          'descripcion': 'No conecta el reloj',
          'prioridad': 'Alta',
          'estado': 'Abierta',
          'usuario_email': 'juan@empresa.com',
          'usuario_nombre': 'Juan',
          'version': 1,
        },
        {
          'id': 'INC-102',
          'titulo': 'Error en Catálogo',
          'descripcion': 'Falta imagen de arma',
          'prioridad': 'Baja',
          'estado': 'Resuelta',
          'usuario_email': 'pedro@empresa.com',
          'usuario_nombre': 'Pedro',
          'version': 2,
        }
      ];

      await db.cacheIncidencias(neonDocs);

      // Admin ve todas
      final all = await db.getCachedIncidencias(isAdmin: true);
      expect(all.length, equals(2));

      // Usuario juan solo ve la suya
      final juanItems = await db.getCachedIncidencias(userEmail: 'juan@empresa.com', isAdmin: false);
      expect(juanItems.length, equals(1));
      expect(juanItems.first['id'], equals('INC-101'));
    });

    test('Registra reporte en modo offline con bandera pending_create y lo reconcilia', () async {
      await db.saveOfflineIncidencia({
        'id': 'INC-OFF-01',
        'titulo': 'Falla sin señal Wi-Fi',
        'descripcion': 'Reportado desde almacén subterráneo',
        'prioridad': 'Media',
        'dispositivo_origen': 'Pixel 7 (Técnico A)',
        'usuario_email': 'tecnico@empresa.com',
        'usuario_nombre': 'Técnico A'
      });

      // Debe aparecer en pendientes de sincronización
      final pending = await db.getPendingOfflineIncidencias();
      expect(pending.length, equals(1));
      expect(pending.first['sync_status'], equals('pending_create'));

      // Al reconciliar con la nube, pasa a synced con version actualizada
      await db.markAsSynced('INC-OFF-01', 1);
      final pendingAfter = await db.getPendingOfflineIncidencias();
      expect(pendingAfter.isEmpty, isTrue);

      final synced = await db.getCachedIncidencias(isAdmin: true);
      expect(synced.first['sync_status'], equals('synced'));
      expect(synced.first['version'], equals(1));
    });

    test('Actualiza versión y estado ante evento SSE sin duplicar registros', () async {
      final initial = [
        {
          'id': 'INC-200',
          'titulo': 'Router Desconectado',
          'descripcion': 'Sin red',
          'estado': 'Abierta',
          'usuario_email': 'redes@empresa.com',
          'version': 1,
        }
      ];
      await db.cacheIncidencias(initial);

      // Simula evento SSE de actualización por admin
      final updated = [
        {
          'id': 'INC-200',
          'titulo': 'Router Desconectado',
          'descripcion': 'Sin red',
          'estado': 'En Proceso',
          'usuario_email': 'redes@empresa.com',
          'version': 2,
        }
      ];
      await db.cacheIncidencias(updated);

      final records = await db.getCachedIncidencias(isAdmin: true);
      expect(records.length, equals(1)); // No duplica
      expect(records.first['estado'], equals('En Proceso'));
      expect(records.first['version'], equals(2));
    });
  });
}

