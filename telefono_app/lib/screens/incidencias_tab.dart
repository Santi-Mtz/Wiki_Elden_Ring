import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../providers/ecosystem_state.dart';
import '../services/sqlite_incidencias_db.dart';

/// Pestaña de Gestión de Incidencias Técnicas entre Dispositivos (Práctica 9)
/// Combina Neon Serverless PostgreSQL en la nube, almacenamiento local en SQLite,
/// propagación en tiempo real por SSE y Control de Concurrencia Optimista (OCC).
class IncidenciasTab extends StatefulWidget {
  const IncidenciasTab({super.key});

  @override
  State<IncidenciasTab> createState() => _IncidenciasTabState();
}

class _IncidenciasTabState extends State<IncidenciasTab> {
  final SqliteIncidenciasDb _sqlite = SqliteIncidenciasDb.instance;

  List<Map<String, dynamic>> _incidencias = [];
  int _pendingOfflineCount = 0;
  bool _isLoading = false;
  String? _statusBanner;

  // Canal SSE
  http.Client? _sseClient;
  StreamSubscription? _sseSub;
  bool _isSseConnected = false;

  bool _checkIsAdmin(EcosystemState state) {
    final role = state.user?['role']?.toString().trim().toLowerCase();
    final email = state.user?['email']?.toString().trim().toLowerCase() ?? '';
    // Si el correo es santimtzh@gmail.com, opera estrictamente como usuario normal (Mis Incidencias)
    if (email == 'santimtzh@gmail.com') return false;
    return role == 'admin';
  }

  String _getUserEmail(EcosystemState state) {
    return state.user?['email']?.toString().trim().toLowerCase() ?? 'santimtzh@gmail.com';
  }

  String _getUserName(EcosystemState state) {
    return state.user?['nombre']?.toString().trim() ?? 'Santiago Martínez';
  }

  @override
  void initState() {
    super.initState();
    _loadFromLocalSqlite();
    _fetchFromNeonCloud();
    _connectIncidenciasSSE();
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    _sseClient?.close();
    super.dispose();
  }

  Future<void> _loadFromLocalSqlite() async {
    final state = Provider.of<EcosystemState>(context, listen: false);
    final bool isAdmin = _checkIsAdmin(state);
    final userEmail = _getUserEmail(state);

    final cached = await _sqlite.getCachedIncidencias(
      userEmail: isAdmin ? null : userEmail,
      isAdmin: isAdmin,
    );
    final pending = await _sqlite.getPendingOfflineIncidencias();

    if (mounted) {
      setState(() {
        _incidencias = cached;
        _pendingOfflineCount = pending.length;
      });
    }
  }

  Future<void> _fetchFromNeonCloud() async {
    setState(() => _isLoading = true);
    final state = Provider.of<EcosystemState>(context, listen: false);
    final url = '${state.activeServerUrl}/api/incidencias';

    try {
      final headers = {
        'Content-Type': 'application/json',
        if (state.token != null) 'Authorization': 'Bearer ${state.token}',
      };

      final res = await http.get(Uri.parse(url), headers: headers).timeout(
        const Duration(seconds: 4),
        onTimeout: () => http.Response('{"incidencias":[]}', 408),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List<dynamic> list = data['incidencias'] ?? [];
        final mapped = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();

        // Guardar lote en SQLite local
        await _sqlite.cacheIncidencias(mapped);
        await _loadFromLocalSqlite();
      } else {
        await _loadFromLocalSqlite();
      }
    } catch (e) {
      debugPrint('Fallo al consultar Neon Cloud, usando SQLite local: $e');
      await _loadFromLocalSqlite();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _connectIncidenciasSSE() {
    final state = Provider.of<EcosystemState>(context, listen: false);
    final sseUrl = Uri.parse('${state.activeServerUrl}/api/incidencias/events');

    _sseSub?.cancel();
    _sseClient?.close();
    _sseClient = http.Client();

    final req = http.Request('GET', sseUrl);
    req.headers['Accept'] = 'text/event-stream';
    req.headers['Cache-Control'] = 'no-cache';

    _sseClient!.send(req).then((response) {
      if (response.statusCode == 200) {
        if (mounted) setState(() => _isSseConnected = true);
        _sseSub = response.stream.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
          if (line.startsWith('data: ')) {
            try {
              final payload = jsonDecode(line.substring(6));
              final event = payload['event'];
              final data = payload['data'];

              if (event == 'incidencia_creada' || event == 'incidencia_actualizada') {
                if (data != null && data is Map) {
                  _sqlite.cacheIncidencias([Map<String, dynamic>.from(data)]).then((_) {
                    _loadFromLocalSqlite();
                  });
                  HapticFeedback.lightImpact();
                  _showBanner('Evento en tiempo real: ${data['titulo']} ($event)');
                }
              } else if (event == 'incidencia_eliminada') {
                final id = data?['id']?.toString();
                if (id != null) {
                  _sqlite.deleteCachedIncidencia(id).then((_) {
                    _loadFromLocalSqlite();
                  });
                  HapticFeedback.selectionClick();
                  _showBanner('Incidencia $id eliminada en Neon Cloud.');
                }
              }
            } catch (_) {}
          }
        }, onError: (_) {
          if (mounted) setState(() => _isSseConnected = false);
        });
      }
    }).catchError((_) {
      if (mounted) setState(() => _isSseConnected = false);
    });
  }

  void _showBanner(String msg) {
    if (!mounted) return;
    setState(() => _statusBanner = msg);
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) setState(() => _statusBanner = null);
    });
  }

  // -------------------------------------------------------------
  // REPORTE DE INCIDENCIA (ROL USUARIO)
  // -------------------------------------------------------------
  void _openCreateDialog() {
    final tituloCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String prioridad = 'Media';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFF1B1B1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFC6A15B), width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.report_problem, color: Color(0xFFC6A15B)),
              SizedBox(width: 8),
              Text(
                'Reportar Falla Técnica',
                style: TextStyle(color: Color(0xFFC6A15B), fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'El reporte se guardará en Neon Cloud y se sincronizará con la mesa de soporte.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tituloCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Título del Problema',
                    labelStyle: TextStyle(color: Color(0xFFC6A15B)),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Descripción detallada',
                    labelStyle: TextStyle(color: Color(0xFFC6A15B)),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Prioridad:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                DropdownButton<String>(
                  value: prioridad,
                  dropdownColor: const Color(0xFF1B1B1E),
                  style: const TextStyle(color: Colors.white),
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'Baja', child: Text('Baja')),
                    DropdownMenuItem(value: 'Media', child: Text('Media')),
                    DropdownMenuItem(value: 'Alta', child: Text('Alta')),
                    DropdownMenuItem(value: 'Crítica', child: Text('Crítica')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDlgState(() => prioridad = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC6A15B)),
              onPressed: () async {
                final titulo = tituloCtrl.text.trim();
                final desc = descCtrl.text.trim();
                if (titulo.isEmpty || desc.isEmpty) return;

                Navigator.pop(ctx);
                await _submitIncidencia(titulo, desc, prioridad);
              },
              child: const Text('Enviar Reporte', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitIncidencia(String titulo, String desc, String prioridad) async {
    final state = Provider.of<EcosystemState>(context, listen: false);
    final userEmail = _getUserEmail(state);
    final userName = _getUserName(state);

    final payload = {
      'id': 'INC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      'titulo': titulo,
      'descripcion': desc,
      'prioridad': prioridad,
      'dispositivo_origen': 'Móvil ($userName)',
      'usuario_email': userEmail,
      'usuario_nombre': userName,
    };

    // Intentar enviar a Neon Cloud
    try {
      final res = await http.post(
        Uri.parse('${state.activeServerUrl}/api/incidencias'),
        headers: {
          'Content-Type': 'application/json',
          if (state.token != null) 'Authorization': 'Bearer ${state.token}',
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 4));

      if (res.statusCode == 201) {
        final data = jsonDecode(res.body)['incidencia'];
        await _sqlite.cacheIncidencias([Map<String, dynamic>.from(data)]);
        await _loadFromLocalSqlite();
        HapticFeedback.lightImpact();
        _showBanner('Incidencia registrada exitosamente en Neon Cloud');
      } else {
        // Fallback a SQLite local si el servidor falla
        await _sqlite.saveOfflineIncidencia(payload);
        await _loadFromLocalSqlite();
        _showBanner('Guardado en SQLite local como pendiente');
      }
    } catch (_) {
      await _sqlite.saveOfflineIncidencia(payload);
      await _loadFromLocalSqlite();
      _showBanner('Red inaccesible: Guardado en SQLite local');
    }
  }

  // -------------------------------------------------------------
  // GESTIÓN Y EDICIÓN POR ADMINISTRADOR (CON CONTROL OCC 409)
  // -------------------------------------------------------------
  void _openAdminManageDialog(Map<String, dynamic> item) {
    String estado = item['estado']?.toString() ?? 'Abierta';
    String prioridad = item['prioridad']?.toString() ?? 'Media';
    final notasCtrl = TextEditingController(text: item['notas_resolucion']?.toString() ?? '');
    final int versionActual = int.tryParse(item['version']?.toString() ?? '1') ?? 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFF1B1B1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFC6A15B), width: 1.5),
          ),
          title: Row(
            children: [
              const Icon(Icons.admin_panel_settings, color: Color(0xFFC6A15B)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Gestión: ${item['id']} (v$versionActual)',
                  style: const TextStyle(color: Color(0xFFC6A15B), fontSize: 15, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reportado por: ${item['usuario_nombre'] ?? item['usuario_email']}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                Text(
                  'Origen: ${item['dispositivo_origen'] ?? 'Móvil'}',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                const SizedBox(height: 12),
                const Text('Cambiar Estado (Flujo Técnico):', style: TextStyle(color: Colors.white70, fontSize: 12)),
                DropdownButton<String>(
                  value: estado,
                  dropdownColor: const Color(0xFF1B1B1E),
                  style: const TextStyle(color: Colors.white),
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'Abierta', child: Text('Abierta')),
                    DropdownMenuItem(value: 'En Proceso', child: Text('En Proceso')),
                    DropdownMenuItem(value: 'Resuelta', child: Text('Resuelta')),
                    DropdownMenuItem(value: 'Cerrada', child: Text('Cerrada')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDlgState(() => estado = val);
                  },
                ),
                const SizedBox(height: 8),
                const Text('Prioridad:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                DropdownButton<String>(
                  value: prioridad,
                  dropdownColor: const Color(0xFF1B1B1E),
                  style: const TextStyle(color: Colors.white),
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'Baja', child: Text('Baja')),
                    DropdownMenuItem(value: 'Media', child: Text('Media')),
                    DropdownMenuItem(value: 'Alta', child: Text('Alta')),
                    DropdownMenuItem(value: 'Crítica', child: Text('Crítica')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDlgState(() => prioridad = val);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notasCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Notas de resolución técnica',
                    labelStyle: TextStyle(color: Color(0xFFC6A15B)),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC6A15B)),
              onPressed: () async {
                Navigator.pop(ctx);
                await _updateIncidenciaAsAdmin(
                  id: item['id']?.toString() ?? '',
                  estado: estado,
                  prioridad: prioridad,
                  notas: notasCtrl.text.trim(),
                  version: versionActual,
                );
              },
              child: const Text('Guardar en Neon', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateIncidenciaAsAdmin({
    required String id,
    required String estado,
    required String prioridad,
    required String notas,
    required int version,
  }) async {
    final state = Provider.of<EcosystemState>(context, listen: false);

    try {
      final res = await http.put(
        Uri.parse('${state.activeServerUrl}/api/incidencias/$id'),
        headers: {
          'Content-Type': 'application/json',
          if (state.token != null) 'Authorization': 'Bearer ${state.token}',
        },
        body: jsonEncode({
          'estado': estado,
          'prioridad': prioridad,
          'notas_resolucion': notas,
          'version': version,
          'dispositivo_origen': 'Mesa de Ayuda (Administrador)',
        }),
      ).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final updated = jsonDecode(res.body)['incidencia'];
        await _sqlite.cacheIncidencias([Map<String, dynamic>.from(updated)]);
        await _loadFromLocalSqlite();
        HapticFeedback.lightImpact();
        _showBanner('Incidencia $id actualizada a v${updated['version']} en Neon Cloud.');
      } else if (res.statusCode == 409) {
        // DETECCIÓN DE CONFLICTO DE CONCURRENCIA (OCC)
        HapticFeedback.heavyImpact();
        final conflictData = jsonDecode(res.body);
        _showConflictDialog(conflictData);
      } else {
        _showBanner('Error de servidor: ${res.statusCode}');
      }
    } catch (e) {
      _showBanner('Error de red al actualizar: $e');
    }
  }

  void _showConflictDialog(Map<String, dynamic> conflictData) {
    final actual = conflictData['registroActual'] ?? {};
    final msg = conflictData['message'] ?? 'Conflicto de concurrencia detectado.';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2E0B05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Colors.redAccent, width: 2),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.amber, size: 28),
            SizedBox(width: 8),
            Text(
              'Conflicto de Concurrencia',
              style: TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Estado actual en Neon: ${actual['estado'] ?? 'N/A'}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  Text('Modificado por: ${actual['dispositivo_origen'] ?? 'Otro dispositivo'}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  Text('Versión en la nube: v${actual['version'] ?? 'N/A'}', style: const TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tu dispositivo intentó guardar sobre una versión desfasada. Para evitar pérdida silenciosa de datos, la nube rechazó la operación.',
              style: TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC6A15B)),
            onPressed: () {
              Navigator.pop(ctx);
              _fetchFromNeonCloud();
            },
            child: const Text('Cargar Última Versión de Neon', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // DETALLE DE INCIDENCIA (VISTA DE LECTURA PARA USUARIO NORMAL)
  // -------------------------------------------------------------
  void _openUserDetailDialog(Map<String, dynamic> item) {
    final estado = item['estado']?.toString() ?? 'Abierta';
    final notas = item['notas_resolucion']?.toString() ?? '';

    Color estadoColor = Colors.amber;
    if (estado == 'En Proceso') estadoColor = Colors.lightBlueAccent;
    if (estado == 'Resuelta') estadoColor = Colors.greenAccent;
    if (estado == 'Cerrada') estadoColor = Colors.grey;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B1B1E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFC6A15B), width: 1.5),
        ),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: Color(0xFFC6A15B)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Detalle: ${item['id']}',
                style: const TextStyle(color: Color(0xFFC6A15B), fontSize: 16, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['titulo']?.toString() ?? 'Sin título',
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                item['descripcion']?.toString() ?? '',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const Divider(color: Colors.white24, height: 20),
              Row(
                children: [
                  const Text('Estado: ', style: TextStyle(color: Colors.white60, fontSize: 12)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: estadoColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: estadoColor.withValues(alpha: 0.7)),
                    ),
                    child: Text(
                      estado,
                      style: TextStyle(color: estadoColor, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('Prioridad: ${item['prioridad'] ?? 'Media'}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Text('Versión: v${item['version'] ?? 1} (OCC)', style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
              if (notas.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Respuesta del Administrador:', style: TextStyle(color: Color(0xFFC6A15B), fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    notas,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar', style: TextStyle(color: Color(0xFFC6A15B))),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // RECONCILIACIÓN OFFLINE: Subir cola de SQLite a Neon Cloud
  // -------------------------------------------------------------
  Future<void> _syncPendingOfflineBatch() async {
    final pending = await _sqlite.getPendingOfflineIncidencias();
    if (pending.isEmpty || !mounted) return;

    final state = Provider.of<EcosystemState>(context, listen: false);
    setState(() => _isLoading = true);

    try {
      final res = await http.post(
        Uri.parse('${state.activeServerUrl}/api/incidencias/sync-batch'),
        headers: {
          'Content-Type': 'application/json',
          if (state.token != null) 'Authorization': 'Bearer ${state.token}',
        },
        body: jsonEncode({'pendientes': pending}),
      ).timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final procesados = data['procesados'] ?? [];
        for (final p in procesados) {
          await _sqlite.markAsSynced(p['id'].toString(), p['version'] ?? 1);
        }
        await _loadFromLocalSqlite();
        HapticFeedback.mediumImpact();
        _showBanner('Sincronizados ${procesados.length} reportes offline con Neon Cloud.');
      }
    } catch (e) {
      _showBanner('Error al sincronizar con Neon Cloud: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);
    final accent = state.primaryAccent;
    final bool isAdmin = _checkIsAdmin(state);
    final String userEmail = _getUserEmail(state);

    return Column(
      children: [
        // 1. Barra de estado del servicio
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: const Color(0xFF141416),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.cloud_done,
                    color: Colors.greenAccent,
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Neon Cloud DB',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(
                    _isSseConnected ? Icons.sensors : Icons.sensors_off,
                    color: _isSseConnected ? Colors.cyanAccent : Colors.grey,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _isSseConnected ? 'SSE Activo' : 'SSE Offline',
                    style: TextStyle(
                      color: _isSseConnected ? Colors.cyanAccent : Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 2. Banner de estado / notificaciones en tiempo real
        if (_statusBanner != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            color: const Color(0xFF2E2E34),
            child: Text(
              _statusBanner!,
              style: const TextStyle(color: Colors.amberAccent, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ),

        // 3. Alerta de cola offline pendiente
        if (_pendingOfflineCount > 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFF382305),
            child: Row(
              children: [
                const Icon(Icons.history_toggle_off, color: Colors.orangeAccent, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$_pendingOfflineCount reporte(s) guardado(s) en SQLite local.',
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 11),
                  ),
                ),
                TextButton(
                  onPressed: _syncPendingOfflineBatch,
                  child: const Text('SINCRONIZAR', style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

        // 4. Cabecera del Rol Activo
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAdmin ? 'MESA DE AYUDA Y AUDITORÍA' : 'MIS INCIDENCIAS',
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        color: accent,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Text(
                      isAdmin
                          ? 'Visión Global (Neon Cloud) | Concurrencia (OCC)'
                          : 'Solo tus reportes ($userEmail)',
                      style: const TextStyle(color: Colors.white54, fontSize: 10),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (!isAdmin)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  icon: const Icon(Icons.add, size: 16, color: Colors.black),
                  label: const Text('REPORTAR', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11)),
                  onPressed: _openCreateDialog,
                )
              else
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                  tooltip: 'Refrescar de Neon Cloud',
                  onPressed: _fetchFromNeonCloud,
                ),
            ],
          ),
        ),

        // 5. Lista de Incidencias
        Expanded(
          child: _isLoading && _incidencias.isEmpty
              ? Center(child: CircularProgressIndicator(color: accent))
              : _incidencias.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.assignment_turned_in, size: 48, color: accent.withValues(alpha: 0.4)),
                          const SizedBox(height: 10),
                          Text(
                            isAdmin
                                ? 'No hay incidencias en la mesa de ayuda.'
                                : 'No has registrado incidencias todavía.',
                            style: const TextStyle(color: Colors.white54, fontSize: 13),
                          ),
                          if (!isAdmin)
                            TextButton(
                              onPressed: _openCreateDialog,
                              child: Text('Toca aquí para reportar una falla', style: TextStyle(color: accent)),
                            ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      itemCount: _incidencias.length,
                      itemBuilder: (ctx, idx) {
                        final item = _incidencias[idx];
                        return _buildIncidenciaCard(item, accent, isAdmin);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildIncidenciaCard(Map<String, dynamic> item, Color accent, bool isAdmin) {
    final estado = item['estado']?.toString() ?? 'Abierta';
    final prioridad = item['prioridad']?.toString() ?? 'Media';
    final version = item['version']?.toString() ?? '1';
    final syncStatus = item['sync_status']?.toString() ?? 'synced';
    final isPending = syncStatus == 'pending_create';

    Color estadoColor = Colors.amber;
    if (estado == 'En Proceso') estadoColor = Colors.lightBlueAccent;
    if (estado == 'Resuelta') estadoColor = Colors.greenAccent;
    if (estado == 'Cerrada') estadoColor = Colors.grey;

    return Card(
      color: const Color(0xFF1B1B1E),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isPending ? Colors.orangeAccent : const Color(0xFF2E2E34),
          width: isPending ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: isAdmin ? () => _openAdminManageDialog(item) : () => _openUserDetailDialog(item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item['titulo']?.toString() ?? 'Sin título',
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: estadoColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: estadoColor.withValues(alpha: 0.7)),
                    ),
                    child: Text(
                      estado,
                      style: TextStyle(color: estadoColor, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item['descripcion']?.toString() ?? '',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Prio: $prioridad',
                      style: const TextStyle(color: Colors.white60, fontSize: 10),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'v$version (OCC)',
                      style: const TextStyle(color: Colors.amberAccent, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    isPending ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
                    size: 14,
                    color: isPending ? Colors.orangeAccent : Colors.greenAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isPending ? 'SQLite Pendiente' : 'Neon Cloud',
                    style: TextStyle(
                      color: isPending ? Colors.orangeAccent : Colors.greenAccent,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const Divider(color: Colors.white12, height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isAdmin ? 'Toca para cambiar estado o resolver' : 'Toca para ver detalle del reporte',
                    style: TextStyle(color: accent, fontSize: 10, fontStyle: FontStyle.italic),
                  ),
                  Text(
                    'ID: ${item['id']}',
                    style: const TextStyle(color: Colors.white38, fontSize: 10),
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

