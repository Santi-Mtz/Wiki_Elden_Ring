import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';
import '../services/weapon_poise_haptic.dart';
import 'catalog_search_bar.dart';
import 'weapon_details_modal.dart';
import 'weapon_thumbnail.dart';

class WeaponCard extends StatelessWidget {
  final Map<String, dynamic> weapon;
  final EcosystemState state;
  final bool isMatched;
  final bool isCurrentMatch;
  final int matchRank;
  final int totalMatches;
  final String searchQuery;

  const WeaponCard({
    super.key,
    required this.weapon,
    required this.state,
    required this.isMatched,
    required this.isCurrentMatch,
    required this.matchRank,
    required this.totalMatches,
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    Color cardColor = state.surfaceCardBg;
    BorderSide cardBorder = BorderSide(
      color: state.cardBorderColor,
      width: state.isLowPowerMode ? 1.8 : 1.0,
    );

    if (isCurrentMatch) {
      cardColor = state.isLowPowerMode
          ? const Color(0xFF220804)
          : const Color(0xFF252115);
      cardBorder = BorderSide(
        color: state.primaryAccent,
        width: 2.2,
      );
    } else if (isMatched) {
      cardBorder = BorderSide(
        color: state.primaryAccent.withValues(alpha: 0.5),
        width: 1.4,
      );
    }

    final String weaponName = weapon['nombre']?.toString() ?? 'Sin nombre';
    final String weaponType = weapon['tipo']?.toString() ?? 'Arma';
    final String weaponRarity = weapon['rareza']?.toString() ?? '1';
    final String weaponDamage = weapon['dano_base']?.toString() ?? 'N/A';
    final String weaponScaling = weapon['escalado']?.toString() ?? 'N/A';
    final String weaponReqs = weapon['requisitos']?.toString() ?? 'N/A';
    final String weaponWeight = weapon['peso']?.toString() ?? '0.0';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: cardBorder,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          // Práctica 1: Weapon Poise - Motor háptico con HapticFeedback según peso del arma
          WeaponPoiseHaptic.triggerForWeight(weapon['peso']);
          WeaponDetailsModal.show(context, weapon: weapon, state: state);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isMatched) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isCurrentMatch
                        ? state.primaryAccent
                        : state.primaryAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: state.primaryAccent,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCurrentMatch ? Icons.arrow_right : Icons.search,
                        size: 14,
                        color: isCurrentMatch ? Colors.black : state.primaryAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isCurrentMatch
                            ? 'Coincidencia actual: $matchRank de $totalMatches'
                            : 'Coincidencia $matchRank de $totalMatches',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isCurrentMatch ? Colors.black : state.primaryAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: state.surfaceInnerBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isCurrentMatch ? state.primaryAccent : state.borderAccent,
                      ),
                    ),
                    child: WeaponThumbnail(weapon: weapon, state: state, size: 60),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HighlightedText(
                          text: weaponName,
                          query: searchQuery,
                          baseStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.white,
                          ),
                          highlightColor: state.primaryAccent,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: state.isLowPowerMode
                                    ? const Color(0xFF331206)
                                    : const Color(0xFF2A2A30),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: state.borderAccent.withValues(alpha: 0.3),
                                ),
                              ),
                              child: HighlightedText(
                                text: weaponType,
                                query: searchQuery,
                                baseStyle: TextStyle(
                                  fontSize: 10,
                                  color: state.primaryAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                                highlightColor: state.primaryAccent,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: state.isLowPowerMode
                                    ? const Color(0xFF200904)
                                    : const Color(0xFF221E14),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: state.borderAccent),
                              ),
                              child: Text(
                                'Rareza $weaponRarity',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: state.secondaryAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        HighlightedText(
                          text: 'Daño: $weaponDamage | Escalado: $weaponScaling',
                          query: searchQuery,
                          baseStyle: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade300,
                          ),
                          highlightColor: state.primaryAccent,
                        ),
                        Text(
                          'Req: $weaponReqs | Peso: $weaponWeight kg',
                          style: TextStyle(
                            fontSize: 11,
                            color: state.isLowPowerMode
                                ? const Color(0xFFC49F98)
                                : const Color(0xFF9E9E9E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      IconButton(
                        tooltip: 'Transmitir a Smart TV',
                        icon: Icon(Icons.tv, color: state.primaryAccent),
                        onPressed: () async {
                          // Práctica 1: Poise háptico al proyectar arma
                          WeaponPoiseHaptic.triggerForWeight(weapon['peso']);
                          final int weaponId = int.tryParse(weapon['id']?.toString() ?? '1') ?? 1;
                          final success = await state.publishWeaponSelect(weaponId);
                          if (context.mounted) {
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
                      ),
                      Text(
                        'A TV',
                        style: TextStyle(
                          fontSize: 9,
                          color: state.primaryAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
