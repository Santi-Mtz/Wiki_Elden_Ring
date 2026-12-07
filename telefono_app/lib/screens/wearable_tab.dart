import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/ecosystem_state.dart';
import '../widgets/server_config_card.dart';
import '../widgets/wearable_ble_card.dart';
import '../widgets/wearable_simulation_card.dart';
import '../widgets/wearable_telemetry_card.dart';
import '../widgets/device_messaging_card.dart';

class WearableTab extends StatefulWidget {
  const WearableTab({super.key});

  @override
  State<WearableTab> createState() => _WearableTabState();
}

class _WearableTabState extends State<WearableTab> {
  late TextEditingController _serverUrlController;
  bool _playTimeAlertShown = false;
  bool _criticalAlertShown = false;

  @override
  void initState() {
    super.initState();
    final state = Provider.of<EcosystemState>(context, listen: false);
    _serverUrlController = TextEditingController(text: state.activeServerUrl);
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (state.heartRate > 120 && (state.bleState == MyConnectionState.connected || state.isSimulating)) {
        if (!_criticalAlertShown) {
          _criticalAlertShown = true;
          _showCriticalAlert(state.heartRate);
        }
      } else if (state.heartRate <= 120) {
        _criticalAlertShown = false;
      }

      if (state.playTimeMinutes >= 120 && (state.bleState == MyConnectionState.connected || state.isSimulating)) {
        _showPlayTimeAlert(state.playTimeMinutes);
      } else if (state.playTimeMinutes == 0) {
        _playTimeAlertShown = false;
      }
    });

    return SingleChildScrollView(
      key: const PageStorageKey<String>('wearable_scroll_key'),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServerConfigCard(controller: _serverUrlController, state: state),
          const SizedBox(height: 16),
          WearableSimulationCard(state: state),
          const SizedBox(height: 16),
          WearableBleCard(state: state),
          const SizedBox(height: 16),
          const DeviceMessagingCard(),
          const SizedBox(height: 24),
          WearableTelemetryCard(
            state: state,
            onResetPlayTime: () {
              state.resetPlayTime();
              _playTimeAlertShown = false;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contador de horas de juego reiniciado.')),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showCriticalAlert(int heartRate) {
    Future.microtask(() {
      if (!mounted) return;
      final state = Provider.of<EcosystemState>(context, listen: false);
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          backgroundColor: state.surfaceCardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: state.primaryAccent, width: 2),
          ),
          title: const Text('ALERTA DE SALUD', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          content: Text(
            'El ritmo cardíaco simulado de tu portador ha superado el umbral crítico de 120 lpm (Lectura: $heartRate lpm). ¡Tu fatiga en Elden Ring es alta!',
            style: const TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Entendido', style: TextStyle(color: state.primaryAccent)),
            ),
          ],
        ),
      );
    });
  }

  void _showPlayTimeAlert(int minutes) {
    if (_playTimeAlertShown) return;
    _playTimeAlertShown = true;

    HapticFeedback.vibrate();
    Future.delayed(const Duration(milliseconds: 300), () => HapticFeedback.vibrate());
    Future.delayed(const Duration(milliseconds: 600), () => HapticFeedback.vibrate());

    Future.microtask(() {
      if (!mounted) return;
      final state = Provider.of<EcosystemState>(context, listen: false);
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          backgroundColor: state.surfaceCardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: state.primaryAccent, width: 2),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amber),
              SizedBox(width: 8),
              Text('ALERTA DE DESCANSO', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            '¡Atención, Sinluz! Has superado 2 horas de juego continuo en Elden Ring (Tiempo acumulado: ${minutes ~/ 60}h ${minutes % 60}m).\n\nTe recomendamos tomar un descanso de 15 minutos, hidratarte y hacer estiramientos activos.',
            style: const TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Entendido', style: TextStyle(color: state.primaryAccent)),
            ),
          ],
        ),
      );
    });
  }
}
