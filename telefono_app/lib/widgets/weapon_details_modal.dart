import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';
import '../services/weapon_poise_haptic.dart';
import 'weapon_thumbnail.dart';

class WeaponDetailsModal {
  static void show(
    BuildContext context, {
    required Map<String, dynamic> weapon,
    required EcosystemState state,
  }) {
    final String weaponName = weapon['nombre']?.toString() ?? 'Ficha de Arma';
    final String weaponType = weapon['tipo']?.toString() ?? 'Arma';
    final String weaponRarity = weapon['rareza']?.toString() ?? '1';
    final String weaponWeight = weapon['peso']?.toString() ?? '0.0';
    final String weaponDesc = weapon['descripcion']?.toString() ?? 'Sin descripcion de lore disponible en los registros.';
    final String weaponDamage = weapon['dano_base']?.toString() ?? 'N/A';
    final String weaponScaling = weapon['escalado']?.toString() ?? 'N/A';
    final String weaponSkill = weapon['habilidad']?.toString() ?? 'Ataque Estandar';
    final String weaponReqs = weapon['requisitos']?.toString() ?? 'N/A';
    final String weaponEffects = weapon['efectos']?.toString() ?? 'Sin efectos';

    // Práctica 1: Poise háptico según peso del arma
    WeaponPoiseHaptic.triggerForWeight(weapon['peso']);
    state.setSelectedWeaponForCast(weapon);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.82,
          decoration: BoxDecoration(
            color: state.surfaceCardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(
              color: state.primaryAccent,
              width: 1.8,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade600,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        weaponName,
                        style: TextStyle(
                          fontFamily: 'Cinzel',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: state.primaryAccent,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: state.surfaceInnerBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: state.borderAccent),
                        ),
                        child: WeaponThumbnail(
                          weapon: weapon,
                          state: state,
                          size: 120,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: state.isLowPowerMode
                                  ? const Color(0xFF331206)
                                  : const Color(0xFF222228),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Tipo: $weaponType',
                              style: TextStyle(
                                color: state.primaryAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: state.isLowPowerMode
                                  ? const Color(0xFF200904)
                                  : const Color(0xFF252115),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: state.borderAccent),
                            ),
                            child: Text(
                              'Rareza $weaponRarity / 5',
                              style: TextStyle(
                                color: state.secondaryAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Peso: $weaponWeight kg',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: state.isLowPowerMode ? const Color(0xFF260A04) : const Color(0xFF211E15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: state.borderAccent),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.vibration, size: 16, color: state.primaryAccent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Control de movimiento: Agita el teléfono para proyectar esta arma a la Smart TV.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: state.secondaryAccent,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Descripcion y Lore',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: state.primaryAccent,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: state.isLowPowerMode
                              ? const Color(0xFF140703)
                              : const Color(0xFF1B1B1F),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: state.cardBorderColor.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          weaponDesc,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade300,
                            fontStyle: FontStyle.italic,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Estadisticas y Parametros de Combate',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: state.primaryAccent,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildStatRow('Daño Base:', weaponDamage, Icons.flash_on, state),
                      _buildStatRow('Escalado:', weaponScaling, Icons.trending_up, state),
                      _buildStatRow('Habilidad:', weaponSkill, Icons.auto_awesome, state),
                      _buildStatRow('Requisitos:', weaponReqs, Icons.fitness_center, state),
                      _buildStatRow('Efectos Pasivos:', weaponEffects, Icons.bubble_chart, state),
                      _buildStatRow('Weapon Poise:', WeaponPoiseHaptic.getTierLabel(weaponWeight), Icons.vibration, state),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () async {
                          // Práctica 1: Poise háptico según peso del arma
                          WeaponPoiseHaptic.triggerForWeight(weapon['peso']);
                          final int weaponId = int.tryParse(weapon['id']?.toString() ?? '1') ?? 1;
                          final success = await state.publishWeaponSelect(weaponId);
                          if (context.mounted) {
                            Navigator.pop(modalCtx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Sincronizado: $weaponName transmitido a Smart TV PWA'
                                      : 'Fallo al sincronizar con Smart TV PWA',
                                ),
                                backgroundColor: success ? Colors.green : Colors.red,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: state.primaryAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.tv, size: 20),
                        label: Text(
                          'Transmitir $weaponName a Smart TV',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      state.setSelectedWeaponForCast(null);
    });
  }

  static Widget _buildStatRow(String label, dynamic value, IconData icon, EcosystemState state) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: state.isLowPowerMode ? const Color(0xFF0F0603) : const Color(0xFF18181C),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: state.cardBorderColor.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: state.primaryAccent),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value?.toString() ?? 'N/A',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
