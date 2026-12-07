import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:provider/provider.dart';
import '../providers/ecosystem_state.dart';

// ==========================================
// WIDGET DE FIRMWARE: ESTADO DE BATERIA
// ==========================================
class BatteryStatusWidget extends StatelessWidget {
  const BatteryStatusWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);
    final level = state.batteryLevel;
    final isLow = state.isLowPowerMode;
    final isCharging = state.batteryState == BatteryState.charging;

    IconData icon;
    if (isCharging) {
      icon = Icons.battery_charging_full;
    } else if (level <= 15) {
      icon = Icons.battery_alert;
    } else if (level <= 30) {
      icon = Icons.battery_3_bar;
    } else if (level <= 60) {
      icon = Icons.battery_5_bar;
    } else {
      icon = Icons.battery_full;
    }

    final accentColor = state.primaryAccent;

    return InkWell(
      onTap: () => _showBatteryDialog(context, state),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        margin: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isLow ? const Color(0xFF260A06) : const Color(0xFF1E1E24),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accentColor, width: isLow ? 1.5 : 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: accentColor),
            const SizedBox(width: 4),
            Text(
              '$level%',
              style: TextStyle(
                color: accentColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBatteryDialog(BuildContext context, EcosystemState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: state.surfaceCardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: state.primaryAccent, width: 2),
        ),
        title: Row(
          children: [
            Icon(Icons.bolt, color: state.primaryAccent),
            const SizedBox(width: 8),
            Text(
              'Firmware de Bateria',
              style: TextStyle(fontFamily: 'Cinzel', color: state.primaryAccent, fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monitoreo nativo del smartphone mediante BatteryManager (Android OS).',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Nivel de Carga:', style: TextStyle(color: Colors.white, fontSize: 13)),
                Text(
                  '${state.batteryLevel}%',
                  style: TextStyle(
                    color: state.primaryAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (state.batteryLevel / 100).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(state.primaryAccent),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Estado de la Pila:', style: TextStyle(color: Colors.white, fontSize: 13)),
                Text(
                  state.batteryState == BatteryState.charging
                      ? 'Conectado / Cargando'
                      : state.batteryState == BatteryState.full
                          ? 'Carga Completa'
                          : 'En uso / Descargando',
                  style: TextStyle(color: Colors.grey.shade300, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Modo Ceniza Apagada:', style: TextStyle(color: Colors.white, fontSize: 13)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: state.isLowPowerMode ? const Color(0xFF38100A) : const Color(0xFF1E3A1E),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: state.cardBorderColor, width: 1.2),
                  ),
                  child: Text(
                    state.isLowPowerMode ? 'ACTIVO (≤ 20%)' : 'NORMAL (> 20%)',
                    style: TextStyle(
                      color: state.isLowPowerMode ? state.secondaryAccent : const Color(0xFFA4FFA4),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white24, height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Simular bateria baja (15%) para evaluar modo ahorro:',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                  ),
                ),
                Switch(
                  value: state.isMockLowBattery,
                  activeThumbColor: state.primaryAccent,
                  onChanged: (_) => state.toggleMockLowBattery(),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cerrar', style: TextStyle(color: state.primaryAccent)),
          ),
        ],
      ),
    );
  }
}
