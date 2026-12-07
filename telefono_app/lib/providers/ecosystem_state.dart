import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../constants.dart';
import '../services/sqlite_weapons_db.dart';
import '../services/weapon_poise_haptic.dart';

enum MyConnectionState {
  disconnected,
  connecting,
  connected,
}

// ESTADO GLOBAL DE LA APLICACION (Provider)
class EcosystemState extends ChangeNotifier {
  String? _token;
  Map<String, dynamic>? _user;
  late List<dynamic> _weapons = List.from(_defaultWeapons);
  String _activeServerUrl = "https://aegis-wiki-backend.onrender.com";

  // BLE States
  MyConnectionState _bleState = MyConnectionState.disconnected;
  BluetoothDevice? _connectedDevice;
  int _playTimeMinutes = 0;
  int _heartRate = 0;
  int _steps = 0;

  // Simulator Fallback Mode
  bool _isSimulating = false;
  Timer? _simulatorTimer;

  // Firmware de Bateria (BatteryManager OS)
  final Battery _battery = Battery();
  int _batteryLevel = 100;
  BatteryState _batteryState = BatteryState.full;
  StreamSubscription<BatteryState>? _batteryStateSub;
  Timer? _batteryPollTimer;
  bool _mockLowBattery = false; // Permite probar el modo bajo consumo en emuladores/pruebas

  // Hardware: Sensor de Acelerometro (Gesto de Lanzamiento a Smart TV por Movimiento)
  StreamSubscription<UserAccelerometerEvent>? _accelerometerSub;
  DateTime _lastShakeTime = DateTime.now();
  int _shakeCount = 0;
  String? _lastShakeMessage;
  bool _isRefreshingCatalog = false;
  DateTime _lastCatalogUpdate = DateTime.now();

  // Control de Movimiento: Lanzamiento rapido a Smart TV
  Map<String, dynamic>? _selectedWeaponForCast;
  int _quickCastCount = 0;
  DateTime? _lastQuickCastTime;
  String? _lastQuickCastWeaponName;

  // Sincronizacion en Tiempo Real SSE (/events/wiki)
  http.Client? _sseClient;
  StreamSubscription? _sseSubscription;
  bool _isRealtimeConnected = false;

  // Práctica 4: Almacenamiento Estructurado SQLite (Archivo del Sinluz)
  bool _isOfflineCacheActive = false;
  int _cachedWeaponsCount = 0;

  // Práctica 5: Código Seguro y Android Keystore AES-256 GCM
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // Firmware de Red: Monitor de Conectividad en Tiempo Real (connectivity_plus)
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  // Práctica 7: Notificaciones Locales (Alerta Diegética de Descanso)
  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _notificationsInitialized = false;

  static final List<Map<String, dynamic>> _defaultWeapons = [
    {
      'id': 1,
      'nombre': "Uchigatana",
      'tipo': "Katana",
      'rareza': 3,
      'peso': 5.5,
      'escalado': "Fue D, Des B",
      'dano_base': "115 Fisico",
      'habilidad': "Desenvainar (Unsheathe)",
      'requisitos': "Fue 11, Des 15",
      'efectos': "Hemorragia pasiva (45)",
      'descripcion': "Katana tradicional forjada en la Tierra de los Juncos. Sus cortes agiles desgarran la carne y acumulan hemorragia letal en el oponente.",
      'asset_img': "assets/weapons/uchigatana_elden_ring_wiki_guide_200px.png",
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/uchigatana_weapon_elden_ring_wiki_guide_200px.png",
    },
    {
      'id': 2,
      'nombre': "Lordsworn's Straight Sword",
      'tipo': "Espada recta",
      'rareza': 2,
      'peso': 3.5,
      'escalado': "Fue C, Des C",
      'dano_base': "115 Fisico",
      'habilidad': "Postura Recta",
      'requisitos': "Fue 10, Des 10",
      'efectos': "Multiplicador critico 110",
      'descripcion': "Espada recta forjada para soldados fieles a los senores de las Tierras Intermedias. Destaca por su versatilidad y su excelente golpe critico.",
      'asset_img': "assets/weapons/lordsworns_straight_sword_straight_sword_weapon_elden_ring_wiki_guide_200px.png",
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/lordsworns_straight_sword_straight_sword_weapon_elden_ring_wiki_guide_200px.png",
    },
    {
      'id': 3,
      'nombre': "Bastard Sword",
      'tipo': "Espadon",
      'rareza': 3,
      'peso': 9.0,
      'escalado': "Fue C, Des D",
      'dano_base': "138 Fisico",
      'habilidad': "Pisar y Tajo Ascendente",
      'requisitos': "Fue 16, Des 10",
      'efectos': "Alto impacto e interrupcion",
      'descripcion': "Espadon de hoja ancha diseñado para blandirse a una o dos manos. Capaz de quebrar la postura de tropas acorazadas mediante tajos contundentes.",
      'asset_img': "assets/weapons/bastard_sword_weapon_elden_ring_wiki_guide_200px.png",
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/bastard_sword_weapon_elden_ring_wiki_guide_200px.png",
    },
    {
      'id': 4,
      'nombre': "Moonveil",
      'tipo': "Katana",
      'rareza': 5,
      'peso': 6.5,
      'escalado': "Fue E, Des B, Int B",
      'dano_base': "73 Fisico + 87 Magia",
      'habilidad': "Luz de Luna Transitoria",
      'requisitos': "Fue 12, Des 18, Int 23",
      'efectos': "Hemorragia (50) + Onda lunar",
      'descripcion': "Katana forjada con piedra refulgente de destello. Al desenvainarse a velocidad luminica proyecta ondas cortantes de energia estelar concentrada.",
      'asset_img': null,
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/moonveil_katana_weapon_elden_ring_wiki_guide_200px.png",
    },
    {
      'id': 5,
      'nombre': "Bloodhound's Fang",
      'tipo': "Espadon curvo",
      'rareza': 4,
      'peso': 11.5,
      'escalado': "Fue C, Des B",
      'dano_base': "141 Fisico",
      'habilidad': "Finta de Sabueso",
      'requisitos': "Fue 18, Des 17",
      'efectos': "Hemorragia pasiva (55)",
      'descripcion': "Espadon de hoja curvada empuñado por los Caballeros Sabueso. Permite realizar una acrobacia evasiva hacia atras seguida de una estocada demoledora.",
      'asset_img': null,
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/bloodhounds_fang_curved_greatsword_weapon_elden_ring_wiki_guide_200px.png",
    },
    {
      'id': 6,
      'nombre': "Greatsword",
      'tipo': "Colosal",
      'rareza': 4,
      'peso': 23.0,
      'escalado': "Fue B, Des D",
      'dano_base': "164 Fisico",
      'habilidad': "Pisoton y Corte Frontal",
      'requisitos': "Fue 31, Des 12",
      'efectos': "Maximo stagger y aplastamiento",
      'descripcion': "Arma colosal de hierro macizo forjada mas alla de la capacidad humana convencional. Cada impacto desata una onda destructiva capaz de derribar gigantes.",
      'asset_img': null,
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/greatsword_weapon_elden_ring_wiki_guide_200px.png",
    },
    {
      'id': 7,
      'nombre': "Golden Halberd",
      'tipo': "Alabarda",
      'rareza': 4,
      'peso': 13.5,
      'escalado': "Fue B, Des E, Fe D",
      'dano_base': "134 Fisico + 87 Sagrado",
      'habilidad': "Voto Dorado",
      'requisitos': "Fue 30, Des 14, Fe 12",
      'efectos': "Bendicion del Arbol Aureo",
      'descripcion': "Pesada alabarda dorada de los Centinelas Agrestes. Canaliza el favor de la Gracia para elevar la potencia de combate de su portador.",
      'asset_img': null,
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/golden_halberd_weapon_elden_ring_wiki_guide_200px.png",
    },
    {
      'id': 8,
      'nombre': "Meteorite Staff",
      'tipo': "Baston",
      'rareza': 3,
      'peso': 4.5,
      'escalado': "Int S",
      'dano_base': "Escalado Magico S",
      'habilidad': "Sin Habilidad (Potencia Gravedad)",
      'requisitos': "Fue 6, Int 18",
      'efectos': "+30% a Hechizos de Gravedad",
      'descripcion': "Baston que alberga un fragmento de meteorito caido del firmamento. Canaliza de forma inmediata los mas oscuros hechizos de atraccion gravitatoria.",
      'asset_img': null,
      'web_img': "https://eldenring.wiki.fextralife.com/file/Elden-Ring/meteorite_staff_weapon_elden_ring_wiki_guide_200px.png",
    },
  ];

  EcosystemState() {
    _loadSession();
    _initBatteryMonitoring();
    _initShakeDetection();
    _initConnectivityMonitoring();
    _initNotifications();
    _initSqliteCache();
    _connectWikiSSE();
  }

  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  List<dynamic> get weapons => _weapons;
  MyConnectionState get bleState => _bleState;
  int get playTimeMinutes => _playTimeMinutes;
  int get heartRate => _heartRate;
  int get steps => _steps;
  bool get isSimulating => _isSimulating;
  String get activeServerUrl => _activeServerUrl;

  // Práctica 4: Getters de Caché Local Estructurada SQLite (Archivo del Sinluz)
  bool get isOfflineCacheActive => _isOfflineCacheActive;
  int get cachedWeaponsCount => _cachedWeaponsCount;

  // Estado de conexion en tiempo real SSE
  bool get isRealtimeConnected => _isRealtimeConnected;

  // Control de Movimiento: Lanzamiento a Smart TV
  Map<String, dynamic>? get selectedWeaponForCast => _selectedWeaponForCast;
  int get quickCastCount => _quickCastCount;
  DateTime? get lastQuickCastTime => _lastQuickCastTime;
  String? get lastQuickCastWeaponName => _lastQuickCastWeaponName;

  void setSelectedWeaponForCast(Map<String, dynamic>? weapon) {
    _selectedWeaponForCast = weapon;
    notifyListeners();
  }

  // Getters de Bateria
  int get batteryLevel => _mockLowBattery ? 15 : _batteryLevel;
  BatteryState get batteryState => _batteryState;
  bool get isLowPowerMode => batteryLevel <= 20;
  bool get isMockLowBattery => _mockLowBattery;

  // Paleta Dinamica: Modo Normal (Oro Erdtree) vs Modo Ceniza Apagada (Rojo Ascua Oscuro de Bajo Brillo y Negro OLED)
  Color get primaryAccent => isLowPowerMode ? const Color(0xFFB83A28) : const Color(0xFFC6A15B); // Rojo Ascua Oscuro (#B83A28) vs Oro Erdtree (#C6A15B)
  Color get secondaryAccent => isLowPowerMode ? const Color(0xFFC86842) : const Color(0xFFE5C17D);
  Color get surfaceCardBg => isLowPowerMode ? const Color(0xFF000000) : const Color(0xFF1B1B1E); // True Black OLED puro (Pixeles apagados) vs Gris Carbon
  Color get surfaceInnerBg => isLowPowerMode ? const Color(0xFF0E0403) : const Color(0xFF141416); // Fondo interno ceniciento
  Color get cardBorderColor => isLowPowerMode ? const Color(0xFF8A281A) : const Color(0xFF2E2E34); // Bordes rojo oscuro atenuados
  Color get borderAccent => isLowPowerMode ? const Color(0xFF8A281A).withValues(alpha: 0.6) : const Color(0xFFC6A15B).withValues(alpha: 0.35);
  Color get scaffoldBgColor => isLowPowerMode ? const Color(0xFF000000) : const Color(0xFF121214); // OLED puro apagado
  Color get appBarBgColor => isLowPowerMode ? const Color(0xFF140604) : const Color(0xFF18181B); // Barra superior cenicienta oscura
  Color get bottomBarBgColor => isLowPowerMode ? const Color(0xFF120503) : const Color(0xFF18181B); // Barra inferior cenicienta oscura

  // Getters de Sacudida / Control de Movimiento
  int get shakeCount => _shakeCount;
  String? get lastShakeMessage => _lastShakeMessage;
  bool get isRefreshingCatalog => _isRefreshingCatalog;
  DateTime get lastCatalogUpdate => _lastCatalogUpdate;
  String get lastSyncTimeString {
    final h = _lastCatalogUpdate.hour.toString().padLeft(2, '0');
    final m = _lastCatalogUpdate.minute.toString().padLeft(2, '0');
    final s = _lastCatalogUpdate.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void toggleMockLowBattery() {
    _mockLowBattery = !_mockLowBattery;
    HapticFeedback.heavyImpact();
    notifyListeners();
  }

  void triggerManualShake() {
    _handleShakeAction("Gesto manual de lanzamiento ejecutado");
  }

  Future<void> _handleShakeAction(String reason) async {
    _shakeCount++;
    _lastShakeMessage = reason;

    // Si el usuario tiene una ficha de arma abierta, el gesto la lanza a la Smart TV
    if (_selectedWeaponForCast != null) {
      final weapon = _selectedWeaponForCast!;
      // Práctica 1: Poise háptico según peso del arma lanzada
      await WeaponPoiseHaptic.triggerForWeight(weapon['peso']);
      final int weaponId = int.tryParse(weapon['id']?.toString() ?? '1') ?? 1;
      _lastQuickCastWeaponName = weapon['nombre']?.toString() ?? 'Arma';
      _lastQuickCastTime = DateTime.now();
      _quickCastCount++;
      await publishWeaponSelect(weaponId);
    } else {
      _lastQuickCastWeaponName = null;
    }
    notifyListeners();
  }

  Future<void> _initShakeDetection() async {
    try {
      _accelerometerSub = userAccelerometerEventStream().listen((UserAccelerometerEvent event) {
        // Calculo de la magnitud de la aceleracion del usuario (sin gravedad estatica)
        final double magnitude = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
        final DateTime now = DateTime.now();

        // Umbral calibrado de sacudida intencional y firme (> 22.0 m/s2) con debouncing de 1.8 segundos
        // Evita disparos involuntarios al caminar o manipular el movil con movimientos suaves
        if (magnitude > 22.0 && now.difference(_lastShakeTime).inMilliseconds > 1800) {
          _lastShakeTime = now;
          _handleShakeAction("Sacudida intencional detectada mediante sensor acelerometro");
        }
      });
    } catch (e) {
      debugPrint("Fallo al inicializar acelerometro: $e");
    }
  }

  Future<void> _initBatteryMonitoring() async {
    try {
      _batteryLevel = await _battery.batteryLevel;
      _batteryState = await _battery.batteryState;
      _batteryStateSub = _battery.onBatteryStateChanged.listen((BatteryState state) async {
        _batteryState = state;
        try {
          _batteryLevel = await _battery.batteryLevel;
        } catch (_) {}
        notifyListeners();
      });
      // Sondeo periodico cada 30 segundos para reflejar drenaje
      _batteryPollTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
        try {
          final level = await _battery.batteryLevel;
          if (level != _batteryLevel) {
            _batteryLevel = level;
            notifyListeners();
          }
        } catch (_) {}
      });
    } catch (e) {
      debugPrint("Fallo al inicializar firmware de bateria: $e");
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sseReconnectTimer?.cancel();
    _sseSubscription?.cancel();
    _sseClient?.close();
    _accelerometerSub?.cancel();
    _batteryStateSub?.cancel();
    _connectivitySub?.cancel();
    _batteryPollTimer?.cancel();
    _simulatorTimer?.cancel();
    super.dispose();
  }

  bool get isAuthenticated => _token != null;

  Future<void> _initConnectivityMonitoring() async {
    try {
      final connectivity = Connectivity();
      final initialResults = await connectivity.checkConnectivity();
      _handleConnectivityChange(initialResults);
      _connectivitySub = connectivity.onConnectivityChanged.listen(_handleConnectivityChange);
    } catch (e) {
      debugPrint("Fallo al inicializar connectivity_plus: $e");
    }
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final bool offline = results.isEmpty || results.contains(ConnectivityResult.none);
    if (offline && !_isOfflineCacheActive) {
      _isOfflineCacheActive = true;
      _fallbackToSqlite();
      notifyListeners();
    } else if (!offline && _isOfflineCacheActive) {
      _isOfflineCacheActive = false;
      fetchCatalog();
      notifyListeners();
    }
  }

  Future<void> _initNotifications() async {
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) return;
    try {
      const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const InitializationSettings initSettings = InitializationSettings(android: androidSettings);
      await _notificationsPlugin.initialize(initSettings);
      _notificationsInitialized = true;
    } catch (e) {
      debugPrint("Fallo al inicializar flutter_local_notifications: $e");
    }
  }

  Future<void> showRestNotification({String? title, String? message}) async {
    if (!_notificationsInitialized) await _initNotifications();
    try {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'canal_salud_elden',
        'Salud del Sinluz - Descanso',
        channelDescription: 'Alertas diegéticas de descanso y tiempo de sesión prolongada',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );
      const NotificationDetails notifDetails = NotificationDetails(android: androidDetails);
      await _notificationsPlugin.show(
        101,
        title ?? '[Alerta] Gracia Perdida',
        message ?? 'Has alcanzado 2 horas de sesión continua. Es momento de descansar junto a la Gracia.',
        notifDetails,
      );
    } catch (e) {
      debugPrint("Error mostrando notificacion local: $e");
    }
  }

  Future<void> _loadSession() async {
    try {
      _token = await _secureStorage.read(key: 'auth_token');
      final userJson = await _secureStorage.read(key: 'auth_user');
      if (userJson != null) {
        _user = jsonDecode(userJson);
      }
    } catch (_) {
      // Fallback a SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('auth_token');
      final userJson = prefs.getString('auth_user');
      if (userJson != null) {
        _user = jsonDecode(userJson);
      }
    }
    final prefs = await SharedPreferences.getInstance();
    _activeServerUrl = prefs.getString('server_url') ?? "https://aegis-wiki-backend.onrender.com";
    notifyListeners();
    if (isAuthenticated) {
      fetchCatalog();
    }
  }

  Future<void> updateServerUrl(String newUrl) async {
    String cleanUrl = newUrl.trim();
    if (cleanUrl.endsWith('/')) {
      cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
    }
    _activeServerUrl = cleanUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', _activeServerUrl);
    notifyListeners();
    _connectWikiSSE();
    if (isAuthenticated) {
      fetchCatalog();
    }
  }

  Future<void> saveSession(String token, Map<String, dynamic> user) async {
    _token = token;
    _user = user;
    try {
      await _secureStorage.write(key: 'auth_token', value: token);
      await _secureStorage.write(key: 'auth_user', value: jsonEncode(user));
    } catch (e) {
      debugPrint("Error escribiendo en SecureStorage: $e");
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('auth_user', jsonEncode(user));
    notifyListeners();
    _connectWikiSSE();
    fetchCatalog();
  }

  Future<void> clearSession() async {
    _token = null;
    _user = null;
    try {
      await _secureStorage.delete(key: 'auth_token');
      await _secureStorage.delete(key: 'auth_user');
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_user');
    _stopSimulation();
    _disconnectBLE();
    notifyListeners();
  }

  // Conexion en Tiempo Real SSE con el Backend (/events/wiki)
  void _connectWikiSSE() {
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return;
    }
    _sseSubscription?.cancel();
    _sseClient?.close();

    final client = http.Client();
    _sseClient = client;

    try {
      final uri = Uri.parse('$_activeServerUrl/events/wiki');
      final request = http.Request('GET', uri);
      request.headers['Accept'] = 'text/event-stream';
      request.headers['Cache-Control'] = 'no-cache';

      client.send(request).then((response) {
        if (response.statusCode == 200) {
          _isRealtimeConnected = true;
          notifyListeners();
          _sseSubscription = response.stream
              .transform(utf8.decoder)
              .transform(const LineSplitter())
              .listen((line) {
            if (line.startsWith('data:')) {
              final jsonStr = line.substring(5).trim();
              if (jsonStr.isNotEmpty) {
                try {
                  final data = jsonDecode(jsonStr);
                  if (data is Map) {
                    final type = data['type'];
                    final tables = data['tables'] as List?;
                    final table = data['table'];
                    if (type == 'wiki-update' ||
                        table == 'armas' ||
                        (tables != null && tables.contains('armas'))) {
                      debugPrint('SSE: Actualización en tiempo real de armas recibida');
                      fetchCatalog(silent: true);
                    }
                  }
                } catch (_) {}
              }
            }
          }, onError: (err) {
            _isRealtimeConnected = false;
            notifyListeners();
            _scheduleSseReconnect();
          }, onDone: () {
            _isRealtimeConnected = false;
            notifyListeners();
            _scheduleSseReconnect();
          });
        } else {
          _isRealtimeConnected = false;
          notifyListeners();
          _scheduleSseReconnect();
        }
      }).catchError((err) {
        _isRealtimeConnected = false;
        notifyListeners();
        _scheduleSseReconnect();
      });
    } catch (_) {
      _isRealtimeConnected = false;
      notifyListeners();
      _scheduleSseReconnect();
    }
  }

  Timer? _sseReconnectTimer;
  bool _isDisposed = false;

  void _scheduleSseReconnect() {
    if (_isDisposed) return;
    _sseReconnectTimer?.cancel();
    _sseReconnectTimer = Timer(const Duration(seconds: 4), () {
      if (!_isDisposed && hasListeners) {
        _connectWikiSSE();
      }
    });
  }

  // Práctica 4: Almacenamiento Estructurado SQLite (Archivo del Sinluz)
  Future<void> _initSqliteCache() async {
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return;
    }
    try {
      final cached = await SqliteWeaponsDb.instance.getCachedWeapons();
      if (_isDisposed) return;
      if (cached.isNotEmpty) {
        _weapons = cached;
        _cachedWeaponsCount = cached.length;
        _isOfflineCacheActive = true;
        if (hasListeners) notifyListeners();
      } else {
        // Pre-cargar base de datos local SQLite con catálogo de partida
        await SqliteWeaponsDb.instance.cacheWeapons(_defaultWeapons);
        if (_isDisposed) return;
        _cachedWeaponsCount = _defaultWeapons.length;
      }
    } catch (e) {
      debugPrint("Inicialización de caché SQLite: $e");
    }
  }

  Future<void> _fallbackToSqlite() async {
    try {
      final cached = await SqliteWeaponsDb.instance.getCachedWeapons();
      if (_isDisposed) return;
      if (cached.isNotEmpty) {
        _weapons = cached;
        _cachedWeaponsCount = cached.length;
        _isOfflineCacheActive = true;
        if (hasListeners) notifyListeners();
      }
    } catch (e) {
      debugPrint("Fallo al recuperar de caché SQLite: $e");
    }
  }

  Future<void> fetchCatalog({bool silent = false}) async {
    if (!silent) {
      _isRefreshingCatalog = true;
      notifyListeners();
    }
    try {
      final response = await http.get(Uri.parse('$_activeServerUrl/armas')).timeout(
        const Duration(seconds: 4),
        onTimeout: () => http.get(Uri.parse('$backendUrl/armas')),
      );
      if (response.statusCode == 200) {
        final List<dynamic> fetched = jsonDecode(response.body);
        if (fetched.isNotEmpty) {
          _weapons = _mergeCatalogWithRichData(fetched);
          _isOfflineCacheActive = false;
          // Guardado asíncrono en SQLite sin bloquear la interfaz (Práctica 4: Archivo del Sinluz)
          SqliteWeaponsDb.instance.cacheWeapons(_weapons).then((_) async {
            if (_isDisposed) return;
            _cachedWeaponsCount = await SqliteWeaponsDb.instance.getCachedWeaponsCount();
            if (hasListeners) notifyListeners();
          });
        }
      } else {
        await _fallbackToSqlite();
      }
    } catch (e) {
      debugPrint('Error de red al consultar catálogo, conmutando a SQLite: $e');
      await _fallbackToSqlite();
    } finally {
      if (!silent) {
        await Future.delayed(const Duration(milliseconds: 350));
        if (!_isDisposed) {
          _isRefreshingCatalog = false;
          HapticFeedback.lightImpact();
        }
      }
      if (!_isDisposed) {
        _lastCatalogUpdate = DateTime.now();
        if (hasListeners) notifyListeners();
      }
    }
  }

  List<dynamic> _mergeCatalogWithRichData(List<dynamic> fetched) {
    final List<dynamic> merged = [];
    for (final item in fetched) {
      final Map<String, dynamic> weapon = Map<String, dynamic>.from(item as Map);
      final String name = (weapon['nombre'] ?? '').toString().toLowerCase();

      final match = _defaultWeapons.firstWhere(
        (def) =>
            (def['nombre']?.toString().toLowerCase() == name) ||
            (def['id']?.toString() == weapon['id']?.toString()),
        orElse: () => <String, dynamic>{},
      );

      if (match.isNotEmpty) {
        weapon['asset_img'] ??= match['asset_img'];
        weapon['web_img'] ??= match['web_img'];
        weapon['habilidad'] ??= match['habilidad'];
        weapon['dano_base'] ??= match['dano_base'];
        weapon['requisitos'] ??= match['requisitos'];
        weapon['efectos'] ??= match['efectos'];
        weapon['descripcion'] ??= match['descripcion'];
      } else {
        weapon['dano_base'] ??= '110 Fisico';
        weapon['requisitos'] ??= 'Fue 10, Des 10';
        weapon['habilidad'] ??= 'Ataque Estandar';
        weapon['efectos'] ??= 'Sin efectos especiales';
      }
      merged.add(weapon);
    }
    return merged.isNotEmpty ? merged : _weapons;
  }

  // Sincronizar seleccion con la Smart TV
  Future<bool> publishWeaponSelect(int weaponId) async {
    try {
      final headers = {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };
      final response = await http.post(
        Uri.parse('$_activeServerUrl/sync/publish'),
        headers: headers,
        body: jsonEncode({
          'event': 'weapon-select',
          'data': {'id': weaponId}
        }),
      ).timeout(
        const Duration(seconds: 3),
        onTimeout: () => http.post(
          Uri.parse('$backendUrl/sync/publish'),
          headers: headers,
          body: jsonEncode({
            'event': 'weapon-select',
            'data': {'id': weaponId}
          }),
        ),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error al sincronizar con TV: $e');
      return false;
    }
  }

  Future<bool> publishViewMode(String mode) async {
    try {
      final headers = {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };
      final response = await http.post(
        Uri.parse('$_activeServerUrl/sync/publish'),
        headers: headers,
        body: jsonEncode({
          'event': 'view-mode',
          'data': {'mode': mode}
        }),
      ).timeout(
        const Duration(seconds: 3),
        onTimeout: () => http.post(
          Uri.parse('$backendUrl/sync/publish'),
          headers: headers,
          body: jsonEncode({
            'event': 'view-mode',
            'data': {'mode': mode}
          }),
        ),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error al sincronizar vista con TV: $e');
      return false;
    }
  }

  // Activar/Desactivar Simulador local
  void toggleSimulation(bool value) {
    _isSimulating = value;
    if (_isSimulating) {
      _disconnectBLE();
      _startSimulation();
    } else {
      _stopSimulation();
    }
    notifyListeners();
  }

  void _startSimulation() {
    _bleState = MyConnectionState.connected;
    _simulatorTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _steps += (1 + (timer.tick % 3));
      _heartRate = 75 + (timer.tick % 55);
      _playTimeMinutes += 10; // 10 minutos simulados por segundo real
      notifyListeners();
    });
  }

  void _stopSimulation() {
    _simulatorTimer?.cancel();
    _simulatorTimer = null;
    _bleState = MyConnectionState.disconnected;
    _playTimeMinutes = 0;
    _heartRate = 0;
    _steps = 0;
  }

  void resetPlayTime() {
    _playTimeMinutes = 0;
    notifyListeners();
  }

  Future<void> startBLEScan(BuildContext context) async {
    if (_isSimulating) return;
    if (FlutterBluePlus.isScanningNow) {
      debugPrint('Ya hay un escaneo BLE activo. Ignorando.');
      return;
    }

    try {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.location,
      ].request();

      if (statuses[Permission.bluetoothScan]?.isDenied == true ||
          statuses[Permission.bluetoothConnect]?.isDenied == true) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Se requieren permisos de Bluetooth para buscar el reloj.')),
        );
        return;
      }
    } catch (e) {
      debugPrint('Error al solicitar permisos BLE: $e');
    }

    if (!await FlutterBluePlus.isSupported) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bluetooth no soportado en este dispositivo.')),
        );
      }
      return;
    }

    _bleState = MyConnectionState.disconnected;
    notifyListeners();

    try {
      FlutterBluePlus.scanResults.listen((results) {
        debugPrint('--- Cantidad de dispositivos BLE detectados: ${results.length} ---');
        for (ScanResult r in results) {
          final String advLocalName = r.advertisementData.advName;
          final String platName = r.device.platformName;
          final String advertisedUuids = r.advertisementData.serviceUuids.map((g) => g.toString()).join(', ');
          debugPrint('-> Disp: "$platName" | AdvName: "$advLocalName" | UUIDs: [$advertisedUuids] | RSSI: ${r.rssi}');

          final String advLocalNameLower = advLocalName.toLowerCase();
          final String platNameLower = platName.toLowerCase();
          final bool matchesUuid = r.advertisementData.serviceUuids.contains(Guid(serviceUuid)) ||
                                   r.advertisementData.serviceUuids.any((g) => g.toString().toLowerCase() == serviceUuid.toLowerCase());
          final bool matchesName = advLocalNameLower.contains("wearable") ||
                                   advLocalNameLower.contains("aegis") ||
                                   platNameLower.contains("wearable") ||
                                   platNameLower.contains("aegis");

          if (matchesUuid || matchesName) {
            debugPrint('¡COINCIDENCIA ENCONTRADA! Deteniendo escaneo y conectando a: $platName');
            FlutterBluePlus.stopScan();
            _connectToDevice(r.device);
            break;
          }
        }
      });

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error de escaneo BLE: $e')),
        );
      }
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    _bleState = MyConnectionState.connecting;
    notifyListeners();

    try {
      await device.connect(license: License.nonprofit);
      _connectedDevice = device;
      _bleState = MyConnectionState.connected;
      notifyListeners();

      device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.connected) {
          _bleState = MyConnectionState.connected;
        } else {
          _bleState = MyConnectionState.disconnected;
          _connectedDevice = null;
          _playTimeMinutes = 0;
          _heartRate = 0;
          _steps = 0;
        }
        notifyListeners();
      });

      List<BluetoothService> services = await device.discoverServices();
      for (BluetoothService s in services) {
        if (s.uuid == Guid(serviceUuid)) {
          for (BluetoothCharacteristic c in s.characteristics) {
            final sub = c.onValueReceived.listen((value) {
              if (value.isNotEmpty) {
                if (c.uuid == Guid(runesCharUuid)) {
                  _playTimeMinutes = _bytesToInt(value);
                } else if (c.uuid == Guid(hrCharUuid)) {
                  _heartRate = _bytesToInt(value);
                } else if (c.uuid == Guid(stepsCharUuid)) {
                  _steps = _bytesToInt(value);
                }
                notifyListeners();
              }
            });
            device.cancelWhenDisconnected(sub);
            await c.setNotifyValue(true);
          }
        }
      }
    } catch (e) {
      _bleState = MyConnectionState.disconnected;
      _connectedDevice = null;
      notifyListeners();
    }
  }

  void _disconnectBLE() {
    _connectedDevice?.disconnect();
    _connectedDevice = null;
    _bleState = MyConnectionState.disconnected;
  }

  void disconnectBLE() {
    _disconnectBLE();
    _playTimeMinutes = 0;
    _heartRate = 0;
    _steps = 0;
    notifyListeners();
  }

  int _bytesToInt(List<int> bytes) {
    int val = 0;
    for (int i = 0; i < bytes.length; i++) {
      val += bytes[i] << (8 * i);
    }
    return val;
  }
}
