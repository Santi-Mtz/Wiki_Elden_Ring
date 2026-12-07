import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';

class WearableBleCard extends StatelessWidget {
  final EcosystemState state;

  const WearableBleCard({super.key, required this.state});

  Color _getBleStateColor(MyConnectionState bleState) {
    switch (bleState) {
      case MyConnectionState.connected:
        return Colors.green;
      case MyConnectionState.connecting:
        return Colors.orange;
      case MyConnectionState.disconnected:
        return Colors.red;
    }
  }

  IconData _getBleStateIcon(MyConnectionState bleState) {
    switch (bleState) {
      case MyConnectionState.connected:
        return Icons.bluetooth_connected;
      case MyConnectionState.connecting:
        return Icons.bluetooth_searching;
      case MyConnectionState.disconnected:
        return Icons.bluetooth_disabled;
    }
  }

  String _getBleStateText(MyConnectionState bleState) {
    switch (bleState) {
      case MyConnectionState.connected:
        return 'Conectado al Reloj';
      case MyConnectionState.connecting:
        return 'Conectando...';
      case MyConnectionState.disconnected:
        return 'Reloj Desconectado';
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getBleStateColor(state.bleState);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: statusColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                _getBleStateIcon(state.bleState),
                color: statusColor,
              ),
              const SizedBox(width: 12),
              Text(
                _getBleStateText(state.bleState),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          if (!state.isSimulating) ...[
            if (state.bleState == MyConnectionState.disconnected)
              ElevatedButton.icon(
                onPressed: () => state.startBLEScan(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: state.primaryAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const Icon(Icons.bluetooth_searching, size: 16),
                label: const Text('Buscar Reloj', style: TextStyle(fontWeight: FontWeight.bold)),
              )
            else if (state.bleState == MyConnectionState.connecting)
              ElevatedButton.icon(
                onPressed: null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[800],
                  disabledBackgroundColor: Colors.grey[900],
                  disabledForegroundColor: Colors.grey,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.grey,
                  ),
                ),
                label: const Text('Buscando...'),
              )
            else if (state.bleState == MyConnectionState.connected)
              ElevatedButton.icon(
                onPressed: () => state.disconnectBLE(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[900],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const Icon(Icons.bluetooth_disabled, size: 16),
                label: const Text('Desconectar'),
              ),
          ],
        ],
      ),
    );
  }
}
