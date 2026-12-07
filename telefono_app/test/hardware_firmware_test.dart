import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:elden_telefono_app/services/weapon_poise_haptic.dart';
import 'package:elden_telefono_app/services/sqlite_weapons_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Práctica 1: Hardware - Weapon Poise (HapticFeedback según peso)', () {
    test('Calcula correctamente WeaponPoiseTier.heavy para armas > 12.0 kg (Colosales)', () {
      final tier1 = WeaponPoiseHaptic.getTier(23.0); // Greatsword
      final tier2 = WeaponPoiseHaptic.getTier(13.5); // Golden Halberd
      expect(tier1, equals(WeaponPoiseTier.heavy));
      expect(tier2, equals(WeaponPoiseTier.heavy));
      expect(WeaponPoiseHaptic.getTierLabel(23.0), contains('Colosal / Pesada'));
    });

    test('Calcula correctamente WeaponPoiseTier.medium para armas entre 5.0 y 12.0 kg', () {
      final tier1 = WeaponPoiseHaptic.getTier(5.5); // Uchigatana
      final tier2 = WeaponPoiseHaptic.getTier(9.0); // Bastard Sword
      final tier3 = WeaponPoiseHaptic.getTier(11.5); // Bloodhound's Fang
      expect(tier1, equals(WeaponPoiseTier.medium));
      expect(tier2, equals(WeaponPoiseTier.medium));
      expect(tier3, equals(WeaponPoiseTier.medium));
      expect(WeaponPoiseHaptic.getTierLabel(9.0), contains('Media / Equilibrada'));
    });

    test('Calcula correctamente WeaponPoiseTier.light para armas <= 5.0 kg (Ligeras)', () {
      final tier1 = WeaponPoiseHaptic.getTier(3.5); // Lordsworn's Straight Sword
      final tier2 = WeaponPoiseHaptic.getTier(4.5); // Meteorite Staff
      final tier3 = WeaponPoiseHaptic.getTier(1.5); // Daga
      expect(tier1, equals(WeaponPoiseTier.light));
      expect(tier2, equals(WeaponPoiseTier.light));
      expect(tier3, equals(WeaponPoiseTier.light));
      expect(WeaponPoiseHaptic.getTierLabel(3.5), contains('Ligera / Ágil'));
    });

    test('Calcula mayor duración y cantidad de pulsos entre más pesada sea el arma', () {
      expect(WeaponPoiseHaptic.getPulseCount(23.0), equals(4)); // Greatsword colosal (máxima duración)
      expect(WeaponPoiseHaptic.getPulseCount(13.5), equals(3)); // Golden Halberd pesada
      expect(WeaponPoiseHaptic.getPulseCount(9.0), equals(2));  // Bastard Sword media
      expect(WeaponPoiseHaptic.getPulseCount(5.5), equals(2));  // Uchigatana media
      expect(WeaponPoiseHaptic.getPulseCount(3.5), equals(1));  // Lordsworn ligera (mínima duración)
      expect(WeaponPoiseHaptic.getPulseCount(1.5), equals(1));  // Daga ligera
    });

    test('Manejo seguro ante strings o valores nulos de peso', () {
      expect(WeaponPoiseHaptic.parseWeight("23.0"), equals(23.0));
      expect(WeaponPoiseHaptic.parseWeight("9,5"), equals(9.5));
      expect(WeaponPoiseHaptic.parseWeight(null), equals(5.0));
      expect(WeaponPoiseHaptic.parseWeight("invalido"), equals(5.0));
    });
  });

  group('Práctica 4: Almacenamiento estructurado - Archivo del Sinluz (SQLite)', () {
    final dbService = SqliteWeaponsDb.instance;

    setUp(() async {
      await dbService.clearCache();
    });

    test('Guarda y recupera armas en SQLite para consulta offline sin bloqueos', () async {
      final testWeapons = [
        {
          'id': 1,
          'nombre': 'Uchigatana',
          'tipo': 'Katana',
          'rareza': 3,
          'peso': 5.5,
          'escalado': 'Fue D, Des B',
          'dano_base': '115 Fisico',
          'habilidad': 'Desenvainar',
          'requisitos': 'Fue 11, Des 15',
          'efectos': 'Hemorragia (45)',
          'descripcion': 'Katana de la Tierra de los Juncos.',
        },
        {
          'id': 6,
          'nombre': 'Greatsword',
          'tipo': 'Colosal',
          'rareza': 4,
          'peso': 23.0,
          'escalado': 'Fue B, Des D',
          'dano_base': '164 Fisico',
          'habilidad': 'Pisoton',
          'requisitos': 'Fue 31, Des 12',
          'efectos': 'Maximo stagger',
          'descripcion': 'Arma colosal de hierro macizo.',
        },
      ];

      // Guardar lote en SQLite
      await dbService.cacheWeapons(testWeapons);

      // Verificar conteo
      final count = await dbService.getCachedWeaponsCount();
      expect(count, equals(2));

      // Recuperar registros ordenados
      final cached = await dbService.getCachedWeapons();
      expect(cached.length, equals(2));
      expect(cached[0]['nombre'], equals('Uchigatana'));
      expect(cached[0]['peso'], equals(5.5));
      expect(cached[1]['nombre'], equals('Greatsword'));
      expect(cached[1]['peso'], equals(23.0));
    });

    test('Actualiza armas existentes en SQLite sin duplicados (ConflictAlgorithm.replace)', () async {
      final weaponV1 = [
        {'id': 1, 'nombre': 'Uchigatana', 'peso': 5.5, 'dano_base': '115'},
      ];
      await dbService.cacheWeapons(weaponV1);

      // Actualizar con nuevos datos
      final weaponV2 = [
        {'id': 1, 'nombre': 'Uchigatana +25', 'peso': 5.5, 'dano_base': '250'},
      ];
      await dbService.cacheWeapons(weaponV2);

      final count = await dbService.getCachedWeaponsCount();
      expect(count, equals(1)); // No duplicado

      final cached = await dbService.getCachedWeapons();
      expect(cached.first['nombre'], equals('Uchigatana +25'));
      expect(cached.first['dano_base'], equals('250'));
    });
  });
}
