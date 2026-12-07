import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Servicio de almacenamiento estructurado local SQLite (Práctica 4: Archivo del Sinluz)
/// Gestiona la caché de armas para consulta offline sin bloqueos de interfaz.
class SqliteWeaponsDb {
  static final SqliteWeaponsDb instance = SqliteWeaponsDb._internal();
  SqliteWeaponsDb._internal();

  Database? _db;
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  static const String tableName = 'armas_cache';
  static const String dbName = 'aegis_sinluz_cache.db';
  static const int dbVersion = 1;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    // Si corre en Desktop (Windows/Linux) o entorno de tests unitarios, inicializar FFI
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS || WidgetsBinding.instance.runtimeType.toString().contains('Test'))) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    String dbPath;
    try {
      final databasesPath = await getDatabasesPath();
      dbPath = p.join(databasesPath, dbName);
    } catch (_) {
      // Fallback para entornos de prueba
      dbPath = inMemoryDatabasePath;
    }

    return await openDatabase(
      dbPath,
      version: dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableName (
            id INTEGER PRIMARY KEY,
            nombre TEXT NOT NULL,
            tipo TEXT,
            rareza INTEGER,
            peso REAL,
            escalado TEXT,
            dano_base TEXT,
            habilidad TEXT,
            requisitos TEXT,
            efectos TEXT,
            descripcion TEXT,
            asset_img TEXT,
            web_img TEXT,
            updated_at INTEGER
          )
        ''');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_armas_tipo ON $tableName (tipo)');
      },
    );
  }

  /// Guarda o actualiza una lista de armas en SQLite mediante Batch asíncrono
  /// Se ejecuta en segundo plano sin congelar la interfaz del usuario.
  Future<void> cacheWeapons(List<dynamic> weapons) async {
    if (weapons.isEmpty) return;

    try {
      final db = await database;
      final batch = db.batch();
      final now = DateTime.now().millisecondsSinceEpoch;

      for (final w in weapons) {
        if (w is! Map) continue;
        final map = Map<String, dynamic>.from(w);
        final int id = int.tryParse(map['id']?.toString() ?? '0') ?? 0;
        if (id <= 0) continue;

        batch.insert(
          tableName,
          {
            'id': id,
            'nombre': map['nombre']?.toString() ?? '',
            'tipo': map['tipo']?.toString() ?? 'Arma',
            'rareza': int.tryParse(map['rareza']?.toString() ?? '1') ?? 1,
            'peso': double.tryParse(map['peso']?.toString() ?? '0.0') ?? 0.0,
            'escalado': map['escalado']?.toString() ?? '',
            'dano_base': map['dano_base']?.toString() ?? '',
            'habilidad': map['habilidad']?.toString() ?? '',
            'requisitos': map['requisitos']?.toString() ?? '',
            'efectos': map['efectos']?.toString() ?? '',
            'descripcion': map['descripcion']?.toString() ?? '',
            'asset_img': map['asset_img']?.toString(),
            'web_img': map['web_img']?.toString(),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
      _isInitialized = true;
    } catch (e) {
      debugPrint("Fallo al guardar en caché SQLite: $e");
    }
  }

  /// Recupera todas las armas guardadas en SQLite ordenadas por id
  Future<List<Map<String, dynamic>>> getCachedWeapons() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> records = await db.query(
        tableName,
        orderBy: 'id ASC',
      );

      return records.map((r) => Map<String, dynamic>.from(r)).toList();
    } catch (e) {
      debugPrint("Fallo al leer caché SQLite: $e");
      return [];
    }
  }

  /// Obtiene el conteo total de armas almacenadas en SQLite
  Future<int> getCachedWeaponsCount() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) as total FROM $tableName');
      if (result.isNotEmpty) {
        return Sqflite.firstIntValue(result) ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  /// Limpia la tabla de caché SQLite
  Future<void> clearCache() async {
    try {
      final db = await database;
      await db.delete(tableName);
    } catch (_) {}
  }
}
