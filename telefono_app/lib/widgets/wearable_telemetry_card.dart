import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';

class WearableTelemetryCard extends StatelessWidget {
  final EcosystemState state;
  final VoidCallback onResetPlayTime;

  const WearableTelemetryCard({
    super.key,
    required this.state,
    required this.onResetPlayTime,
  });

  String _formatPlayTime(int minutes) {
    final int hours = minutes ~/ 60;
    final int mins = minutes % 60;
    return '${hours}h ${mins}m';
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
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
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Métricas del Portador',
          style: TextStyle(
            fontFamily: 'Cinzel',
            fontSize: 20,
            color: state.primaryAccent,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                'Tiempo de Juego',
                _formatPlayTime(state.playTimeMinutes),
                Icons.timer,
                state.primaryAccent,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildMetricCard(
                'Ritmo Cardíaco',
                '${state.heartRate} lpm',
                Icons.favorite,
                state.heartRate > 120
                    ? Colors.red
                    : (state.isLowPowerMode ? state.primaryAccent : Colors.pinkAccent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildMetricCard(
          'Pasos Recorridos',
          '${state.steps}',
          Icons.directions_walk,
          state.isLowPowerMode ? state.secondaryAccent : Colors.blueAccent,
        ),
        const SizedBox(height: 16),
        Card(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.memory, color: state.primaryAccent, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Hardware y Sensores del Smartphone',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: state.primaryAccent,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Batería (BatteryManager):', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text(
                      '${state.batteryLevel}% (${state.isLowPowerMode ? 'Modo Ceniza' : 'Normal'})',
                      style: TextStyle(
                        color: state.primaryAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Acelerómetro (Sacudidas):', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text(
                      '${state.shakeCount} registradas',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (state.bleState == MyConnectionState.connected || state.isSimulating)
          ElevatedButton.icon(
            onPressed: onResetPlayTime,
            icon: const Icon(Icons.refresh, color: Colors.black),
            label: const Text(
              'Reiniciar Horas de Juego',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9A2A2A),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
      ],
    );
  }
}
