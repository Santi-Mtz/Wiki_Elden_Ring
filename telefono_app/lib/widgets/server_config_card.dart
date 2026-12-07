import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';

class ServerConfigCard extends StatelessWidget {
  final TextEditingController controller;
  final EcosystemState state;

  const ServerConfigCard({
    super.key,
    required this.controller,
    required this.state,
  });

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
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Servidor de Sincronización',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: state.primaryAccent,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'IP del Servidor / PC (con puerto)',
                      hintText: 'http://192.168.1.XX:3000',
                      isDense: true,
                      border: const OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: state.primaryAccent),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    final url = controller.text.trim();
                    if (url.isNotEmpty) {
                      state.updateServerUrl(url);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Servidor actualizado correctamente.'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: state.primaryAccent,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
