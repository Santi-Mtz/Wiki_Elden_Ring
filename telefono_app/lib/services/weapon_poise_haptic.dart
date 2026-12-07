import 'package:flutter/services.dart';

/// Clasificación de impacto háptico según el peso del arma (Weapon Poise)
enum WeaponPoiseTier {
  light,  // Peso <= 5.0 kg (Armas ligeras, dagas, bastones) -> 1 pulso ligero (~30 ms)
  medium, // 5.0 < Peso <= 12.0 kg (Espadas rectas, katanas, espadones) -> 2 pulsos medios (~150 ms)
  heavy,  // Peso > 12.0 kg (Armas colosales, martillos gigantes) -> 3 o 4 pulsos pesados (~300-400 ms)
}

class WeaponPoiseHaptic {
  /// Determina el tier de Poise y ejecuta una vibración cuya duración e intensidad
  /// aumentan progresivamente según el peso del arma.
  static Future<WeaponPoiseTier> triggerForWeight(dynamic rawWeight) async {
    final double weight = parseWeight(rawWeight);
    final tier = getTier(weight);
    final int pulses = getPulseCount(weight);

    switch (tier) {
      case WeaponPoiseTier.heavy:
        // Armas Colosales: Ráfaga de retumbo profundo y prolongado (3 a 4 pulsos continuos)
        for (int i = 0; i < pulses; i++) {
          await HapticFeedback.heavyImpact();
          if (i < pulses - 1) {
            await Future.delayed(const Duration(milliseconds: 80));
          }
        }
        break;

      case WeaponPoiseTier.medium:
        // Armas Medias: Doble pulso firme y definido
        for (int i = 0; i < pulses; i++) {
          await HapticFeedback.mediumImpact();
          if (i < pulses - 1) {
            await Future.delayed(const Duration(milliseconds: 70));
          }
        }
        break;

      case WeaponPoiseTier.light:
        // Armas Ligeras: Un único pulso ágil y breve
        await HapticFeedback.lightImpact();
        break;
    }

    return tier;
  }

  /// Calcula el nivel de Weapon Poise numéricamente
  static WeaponPoiseTier getTier(double weight) {
    if (weight > 12.0) {
      return WeaponPoiseTier.heavy;
    } else if (weight > 5.0) {
      return WeaponPoiseTier.medium;
    } else {
      return WeaponPoiseTier.light;
    }
  }

  /// Devuelve la cantidad de pulsos encadenados según el peso (más pesada = mayor duración)
  static int getPulseCount(double weight) {
    if (weight >= 18.0) return 4; // Muy pesada (ej. Greatsword 23.0 kg): ~350-400 ms
    if (weight > 12.0) return 3;  // Colosal estándar (ej. Golden Halberd 13.5 kg): ~280 ms
    if (weight > 5.0) return 2;   // Media (ej. Bastard Sword 9.0 kg, Uchigatana 5.5 kg): ~150 ms
    return 1;                     // Ligera (ej. Dagas, Bastones <= 5.0 kg): ~30 ms
  }

  /// Convierte el peso a double de manera segura ante cualquier tipo de entrada
  static double parseWeight(dynamic raw) {
    if (raw == null) return 5.0;
    if (raw is num) return raw.toDouble();
    final clean = raw.toString().replaceAll(',', '.').trim();
    return double.tryParse(clean) ?? 5.0;
  }

  /// Nombre diegético del tier para mostrar en la interfaz
  static String getTierLabel(dynamic rawWeight) {
    final weight = parseWeight(rawWeight);
    final tier = getTier(weight);
    final pulses = getPulseCount(weight);
    switch (tier) {
      case WeaponPoiseTier.heavy:
        return 'Colosal / Pesada ($pulses impactos)';
      case WeaponPoiseTier.medium:
        return 'Media / Equilibrada ($pulses impactos)';
      case WeaponPoiseTier.light:
        return 'Ligera / Ágil ($pulses impacto)';
    }
  }
}
