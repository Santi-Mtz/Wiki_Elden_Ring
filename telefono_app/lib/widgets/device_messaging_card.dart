import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/ecosystem_state.dart';

/// Modelo de datos para representar cada paquete o mensaje intercambiado en el canal
class RegistroIntercambio {
  final String origen;  // 'Dispositivo A (Teléfono)' o 'Dispositivo B (Wearable)'
  final String destino; // 'Dispositivo B (Wearable)' o 'Dispositivo A (Teléfono)'
  final String mensaje;
  final String hora;

  RegistroIntercambio({
    required this.origen,
    required this.destino,
    required this.mensaje,
    required this.hora,
  });
}

/// Widget de interacción y canal de comunicación entre dispositivos (Práctica 6 - Unidad 2)
class DeviceMessagingCard extends StatefulWidget {
  const DeviceMessagingCard({super.key});

  @override
  State<DeviceMessagingCard> createState() => _DeviceMessagingCardState();
}

class _DeviceMessagingCardState extends State<DeviceMessagingCard> {
  static const String dispTel = 'Dispositivo A (Teléfono)';
  static const String dispWear = 'Dispositivo B (Wearable)';

  final TextEditingController _mensajeController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<RegistroIntercambio> _historial = [];

  // Requisito 2: Selector del dispositivo emisor
  String _emisorSeleccionado = dispTel;

  @override
  void dispose() {
    _mensajeController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _transmitirMensaje(EcosystemState state) {
    final texto = _mensajeController.text.trim();

    // Requisito 6: Evitar el envío de mensajes vacíos o solo espacios
    if (texto.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text('Error: No se permite transmitir mensajes vacíos.'),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF2C2417),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Colors.orangeAccent),
          ),
        ),
      );
      return;
    }

    final receptor = (_emisorSeleccionado == dispTel) ? dispWear : dispTel;
    final ahora = TimeOfDay.now().format(context);

    // Feedback sensorial de transmisión
    HapticFeedback.lightImpact();

    // Requisito 4 y 5: Registrar y mostrar el mensaje y su emisor en la lista
    setState(() {
      _historial.add(
        RegistroIntercambio(
          origen: _emisorSeleccionado,
          destino: receptor,
          mensaje: texto,
          hora: ahora,
        ),
      );
      _mensajeController.clear();
    });

    // Auto-scroll al elemento más reciente
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    // Requisito 7: Notificación visual cuando se envíe un mensaje
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _emisorSeleccionado == dispTel ? Icons.send_rounded : Icons.sensors,
              color: state.primaryAccent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Transmisión exitosa: [$_emisorSeleccionado] ➔ [$receptor]: "$texto"',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E1E1E),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: state.primaryAccent, width: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);

    return Card(
      color: state.surfaceCardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: state.primaryAccent.withOpacity(0.4), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Requisito 1: Mostrar los nombres de los dos dispositivos del canal
            Row(
              children: [
                Icon(Icons.swap_horiz_rounded, color: state.primaryAccent, size: 24),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Canal MobileConnect: Interacción entre Dispositivos',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.phone_android, size: 16, color: Colors.blueAccent),
                  const SizedBox(width: 4),
                  const Text('Dispositivo A (Teléfono)',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.compare_arrows, size: 16, color: Colors.grey),
                  ),
                  Icon(Icons.watch, size: 16, color: state.primaryAccent),
                  const SizedBox(width: 4),
                  Text('Dispositivo B (Wearable)',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: state.primaryAccent)),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Requisito 2: Permitir seleccionar el dispositivo emisor
            Row(
              children: [
                const Text('Dispositivo Emisor:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Dispositivo A', style: TextStyle(fontSize: 11)),
                        selected: _emisorSeleccionado == dispTel,
                        selectedColor: Colors.blueAccent.withOpacity(0.3),
                        onSelected: (val) {
                          if (val) setState(() => _emisorSeleccionado = dispTel);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Dispositivo B', style: TextStyle(fontSize: 11)),
                        selected: _emisorSeleccionado == dispWear,
                        selectedColor: state.primaryAccent.withOpacity(0.3),
                        onSelected: (val) {
                          if (val) setState(() => _emisorSeleccionado = dispWear);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Requisito 5: Mostrar el mensaje y su emisor en la lista de conversación
            Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white10),
              ),
              child: _historial.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cell_tower, size: 28, color: Colors.grey.shade600),
                          const SizedBox(height: 6),
                          Text(
                            'Canal de comunicación listo.\nEnvía un mensaje o comando para iniciar el intercambio.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      itemCount: _historial.length,
                      itemBuilder: (context, idx) {
                        final reg = _historial[idx];
                        final esTel = reg.origen == dispTel;

                        return Align(
                          alignment: esTel ? Alignment.centerLeft : Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            constraints: const BoxConstraints(maxWidth: 280),
                            decoration: BoxDecoration(
                              color: esTel ? const Color(0xFF132332) : const Color(0xFF2C2417),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: esTel ? Colors.blueAccent.withOpacity(0.6) : state.primaryAccent.withOpacity(0.6),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: esTel ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      esTel ? Icons.phone_android : Icons.watch,
                                      size: 12,
                                      color: esTel ? Colors.lightBlueAccent : state.primaryAccent,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        reg.origen,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: esTel ? Colors.lightBlueAccent : state.primaryAccent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  reg.mensaje,
                                  style: const TextStyle(fontSize: 13, color: Colors.white),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  reg.hora,
                                  style: TextStyle(fontSize: 9, color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),

            // Requisito 3 y 4: Campo de texto y botón de transmisión
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _mensajeController,
                    decoration: InputDecoration(
                      hintText: 'Redactar mensaje desde $_emisorSeleccionado...',
                      hintStyle: const TextStyle(fontSize: 12, color: Colors.white38),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      filled: true,
                      fillColor: Colors.black45,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _transmitirMensaje(state),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _transmitirMensaje(state),
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Transmitir', style: TextStyle(fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: state.primaryAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
