import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/ecosystem_state.dart';
import '../widgets/battery_status_widget.dart';
import 'catalog_tab.dart';
import 'wearable_tab.dart';
import 'incidencias_tab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIdx = 0;
  int _lastHandledShakeCount = 0;

  final List<Widget> _screens = [
    const CatalogTab(),
    const WearableTab(),
    const IncidenciasTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);

    // Feedback reactivo al detectar sacudida (Shake) del acelerometro
    if (state.shakeCount > _lastHandledShakeCount) {
      _lastHandledShakeCount = state.shakeCount;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.vibration, color: state.primaryAccent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.lastQuickCastWeaponName != null
                          ? 'Control de movimiento: ${state.lastQuickCastWeaponName} lanzada a la Smart TV.'
                          : 'Control de movimiento activo: Abre la ficha de un arma y agita el teléfono para proyectarla a la Smart TV.',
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
      });
    }

    final accentColor = state.primaryAccent;
    final activeTabColor = state.primaryAccent;

    return Scaffold(
      backgroundColor: state.scaffoldBgColor,
      appBar: AppBar(
        title: Text(
          _currentIdx == 0
              ? 'CATALOGO'
              : _currentIdx == 1
                  ? 'TELEMETRIA'
                  : 'INCIDENCIAS',
          style: TextStyle(
            fontFamily: 'Cinzel',
            color: accentColor,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.1,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.sync,
              size: 20,
              color: state.isRefreshingCatalog ? Colors.grey : accentColor,
            ),
            tooltip: 'Sincronizar catálogo',
            onPressed: state.isRefreshingCatalog ? null : () => state.fetchCatalog(),
          ),
          IconButton(
            icon: Icon(
              Icons.notifications_active_outlined,
              size: 20,
              color: accentColor,
            ),
            tooltip: 'Emitir Alerta Local de Descanso (Práctica 7)',
            onPressed: () async {
              await state.showRestNotification();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Alerta diegética de descanso enviada a la barra de notificaciones del sistema.'),
                    backgroundColor: Colors.teal,
                    duration: Duration(seconds: 3),
                  ),
                );
              }
            },
          ),
          const BatteryStatusWidget(),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.logout, color: accentColor),
            onPressed: () => state.clearSession(),
          )
        ],
        backgroundColor: state.appBarBgColor,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(
            color: state.primaryAccent,
            height: 2,
          ),
        ),
      ),
      body: Column(
        children: [
          if (state.isLowPowerMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF380D06), Color(0xFF140402)],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: state.cardBorderColor,
                    width: 1.5,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.local_fire_department, color: state.primaryAccent, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MODO CENIZA APAGADA (AHORRO ACTIVO)',
                          style: TextStyle(
                            color: state.secondaryAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          'Bateria al ${state.batteryLevel}%. Interfaz adaptada a Negro OLED y Rojo Ascua atenuado.',
                          style: const TextStyle(color: Color(0xFFC49F98), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E0B05),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: state.cardBorderColor),
                    ),
                    child: Text(
                      'OLED ACTIVO',
                      style: TextStyle(color: state.secondaryAccent, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _currentIdx,
              children: _screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: state.bottomBarBgColor,
          border: Border(
            top: BorderSide(
              color: state.isLowPowerMode ? state.primaryAccent : const Color(0xFF2A2A32),
              width: state.isLowPowerMode ? 2.0 : 1.0,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIdx,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: activeTabColor,
          unselectedItemColor: Colors.grey,
          backgroundColor: state.bottomBarBgColor,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          onTap: (idx) {
            if (_currentIdx != idx) {
              HapticFeedback.selectionClick();
              setState(() => _currentIdx = idx);
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book),
              label: 'Catalogo',
              tooltip: 'Catalogo de Armamento Wiki',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.insights_outlined),
              activeIcon: Icon(Icons.insights),
              label: 'Telemetria',
              tooltip: 'Telemetria y Sensores',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.build_outlined),
              activeIcon: Icon(Icons.build),
              label: 'Incidencias',
              tooltip: 'Mesa de Incidencias Técnicas (Práctica 9)',
            ),
          ],
        ),
      ),
    );
  }
}
