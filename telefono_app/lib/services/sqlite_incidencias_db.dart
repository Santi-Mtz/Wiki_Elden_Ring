import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Servicio de almacenamiento estructurado local SQLite para Incidencias (Práctica 9)
/// Permite persistencia local, operación offline y reconciliación con Neon Cloud DB.
class SqliteIncidenciasDb {
  static final SqliteIncidenciasDb instance = SqliteIncidenciasDb._internal();
  SqliteIncidenciasDb._internal();

  Database? _db;
  static const String tableName = 'incidencias_cache';
  static const String dbName = 'aegis_incidencias_local.db';
  static const int dbVersion = 1;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb &&
        (Platform.isWindows ||
            Platform.isLinux ||
            Platform.isMacOS ||
            WidgetsBinding.instance.runtimeType.toString().contains('Test'))) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    String dbPath;
    try {
      final databasesPath = await getDatabasesPath();
      dbPath = p.join(databasesPath, dbName);
    } catch (_) {
      dbPath = inMemoryDatabasePath;
    }

    return await openDatabase(
      dbPath,
      version: dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableName (
            id TEXT PRIMARY KEY,
            titulo TEXT NOT NULL,
            descripcion TEXT NOT NULL,
            prioridad TEXT NOT NULL DEFAULT 'Media',
            estado TEXT NOT NULL DEFAULT 'Abierta',
            asignado_a TEXT DEFAULT 'Sin Asignar',
            dispositivo_origen TEXT,
            usuario_email TEXT NOT NULL,
            usuario_nombre TEXT,
            notas_resolucion TEXT,
            version INTEGER NOT NULL DEFAULT 1,
            sync_status TEXT NOT NULL DEFAULT 'synced',
            created_at TEXT,
            updated_at TEXT
          )
        ''');
      },
    );
  }

  /// Guarda o actualiza un lote de incidencias descargadas desde Neon Cloud
  Future<void> cacheIncidencias(List<Map<String, dynamic>> items) async {
    final db = await database;
    final batch = db.batch();

    for (final item in items) {
      batch.insert(
        tableName,
        {
          'id': item['id']?.toString() ?? '',
          'titulo': item['titulo']?.toString() ?? '',
          'descripcion': item['descripcion']?.toString() ?? '',
          'prioridad': item['prioridad']?.toString() ?? 'Media',
          'estado': item['estado']?.toString() ?? 'Abierta',
          'asignado_a': item['asignado_a']?.toString() ?? 'Sin Asignar',
          'dispositivo_origen': item['dispositivo_origen']?.toString() ?? '',
          'usuario_email': item['usuario_email']?.toString() ?? '',
          'usuario_nombre': item['usuario_nombre']?.toString() ?? '',
          'notas_resolucion': item['notas_resolucion']?.toString() ?? '',
          'version': int.tryParse(item['version']?.toString() ?? '1') ?? 1,
          'sync_status': 'synced',
          'created_at': item['created_at']?.toString() ?? DateTime.now().toIso8601String(),
          'updated_at': item['updated_at']?.toString() ?? DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Guarda una incidencia localmente cuando el dispositivo está sin red (offline)
  Future<void> saveOfflineIncidencia(Map<String, dynamic> item) async {
    final db = await database;
    await db.insert(
      tableName,
      {
        'id': item['id']?.toString() ?? 'INC-LOCAL-${DateTime.now().millisecondsSinceEpoch}',
        'titulo': item['titulo']?.toString() ?? '',
        'descripcion': item['descripcion']?.toString() ?? '',
        'prioridad': item['prioridad']?.toString() ?? 'Media',
        'estado': 'Abierta',
        'asignado_a': 'Sin Asignar',
        'dispositivo_origen': item['dispositivo_origen']?.toString() ?? 'Móvil Offline',
        'usuario_email': item['usuario_email']?.toString() ?? '',
        'usuario_nombre': item['usuario_nombre']?.toString() ?? '',
        'notas_resolucion': '',
        'version': 1,
        'sync_status': 'pending_create',
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Consulta incidencias desde SQLite (con filtro opcional de usuario si no es admin)
  Future<List<Map<String, dynamic>>> getCachedIncidencias({
    String? userEmail,
    bool isAdmin = false,
  }) async {
    final db = await database;
    if (isAdmin || userEmail == null || userEmail.isEmpty) {
      return await db.query(tableName, orderBy: 'updated_at DESC');
    }

    return await db.query(
      tableName,
      where: 'LOWER(usuario_email) = LOWER(?)',
      whereArgs: [userEmail],
      orderBy: 'updated_at DESC',
    );
  }

  /// Obtiene los reportes que se crearon offline y están pendientes de subir a Neon Cloud
  Future<List<Map<String, dynamic>>> getPendingOfflineIncidencias() async {
    final db = await database;
    return await db.query(
      tableName,
      where: 'sync_status = ?',
      whereArgs: ['pending_create'],
    );
  }

  /// Marca una incidencia como sincronizada con la nube
  Future<void> markAsSynced(String id, int version) async {
    final db = await database;
    await db.update(
      tableName,
      {
        'sync_status': 'synced',
        'version': version,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Elimina una incidencia de SQLite local
  Future<void> deleteCachedIncidencia(String id) async {
    final db = await database;
    await db.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }

  /// Limpia la caché local (para pruebas unitarias)
  Future<void> clearCache() async {
    final db = await database;
    await db.delete(tableName);
  }
}

