import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';

class WearableSimulationCard extends StatelessWidget {
  final EcosystemState state;

  const WearableSimulationCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: state.surfaceCardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: state.cardBorderColor,
          width: state.isLowPowerMode ? 1.8 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Simulador de Sesión Autónoma',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  'Genera telemetría de juego (tiempo, ritmo y pasos)',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            Switch(
              value: state.isSimulating,
              onChanged: (val) => state.toggleSimulation(val),
              activeThumbColor: state.primaryAccent,
            ),
          ],
        ),
      ),
    );
  }
}
