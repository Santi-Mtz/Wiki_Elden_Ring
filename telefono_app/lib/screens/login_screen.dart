import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import '../constants.dart';
import '../providers/ecosystem_state.dart';
import '../widgets/battery_status_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Constantes de seguridad y longitud solicitadas
  static const int maxUsernameLength = 30; // Máximo 30 caracteres para usuario/correo
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 12;

  // Credenciales válidas para el acceso simulado de prueba
  static const Map<String, String> _testCredentials = {
    'adm': 'password123',
    'dev': 'password123',
    'usr': 'password123',
    'admin': 'password123',
    'usuario_prueba': 'password123',
    'prueba@aegis.com': 'Prueba1234!',
    'santimtzh@gmail.com': 'password123',
  };

  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  late TextEditingController _serverUrlController;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = Provider.of<EcosystemState>(context, listen: false);
    _serverUrlController = TextEditingController(text: state.activeServerUrl);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  void _showServerConfigDialog(BuildContext context, EcosystemState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: state.surfaceCardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: state.cardBorderColor),
        ),
        title: Row(
          children: [
            Icon(Icons.tune, color: state.primaryAccent, size: 20),
            const SizedBox(width: 8),
            Text(
              'Ajustes de Servidor',
              style: TextStyle(
                color: state.primaryAccent,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Configura la IP o endpoint del backend si pruebas en red local:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _serverUrlController,
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'URL del Servidor',
                hintText: 'https://aegis-wiki-backend.onrender.com',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              final url = _serverUrlController.text.trim();
              if (url.isNotEmpty) {
                state.updateServerUrl(url);
                Navigator.pop(ctx);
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
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final rawUser = _usernameController.text;
    final rawPassword = _passwordController.text;

    // 1. Validar que ambos campos contengan información y evitar usuario con solo espacios
    if (rawUser.trim().isEmpty || rawPassword.isEmpty) {
      setState(() => _error = "Por favor complete todos los campos requeridos.");
      return;
    }

    // 2. Rechazar entradas que superen la longitud máxima definida (máximo 3 caracteres)
    if (rawUser.length > maxUsernameLength) {
      setState(() => _error = "El usuario supera la longitud máxima de $maxUsernameLength caracteres.");
      return;
    }

    // 3. Comprobar que la contraseña tenga entre 8 y 12 caracteres
    if (rawPassword.length < minPasswordLength || rawPassword.length > maxPasswordLength) {
      setState(() => _error = "La contraseña debe tener entre $minPasswordLength y $maxPasswordLength caracteres.");
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final state = Provider.of<EcosystemState>(context, listen: false);

    // 4. Verificación de credenciales de prueba para Acceso Simulado
    final normalizedUser = rawUser.trim().toLowerCase();
    final bool isTestUserValid = _testCredentials.containsKey(normalizedUser) &&
        _testCredentials[normalizedUser] == rawPassword;

    if (isTestUserValid) {
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      // Mostrar mensaje visible de acceso simulado
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.verified_user, color: Colors.white),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Acceso simulado: Inicio de sesión exitoso con credenciales de prueba.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.teal.shade700,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Iniciar sesión con datos simulados
      await state.saveSession(
        'mock_token_test_session_${DateTime.now().millisecondsSinceEpoch}',
        {
          'id': 999,
          'nombre': normalizedUser == 'adm' || normalizedUser == 'admin'
              ? 'Administrador'
              : (normalizedUser == 'santimtzh@gmail.com' ? 'Santiago Martínez' : 'Usuario Evaluador'),
          'email': normalizedUser.contains('@') ? normalizedUser : '$normalizedUser@aegis.com',
          'role': normalizedUser == 'adm' || normalizedUser == 'admin' ? 'admin' : 'user',
          'is_mock': true,
        },
      );
      return;
    }

    // 5. Autenticación con servidor real si no son credenciales simuladas
    // NOTA DE SEGURIDAD: Evitar imprimir contraseñas o datos sensibles en Logcat / consola.
    try {
      final response = await http.post(
        Uri.parse('${state.activeServerUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': rawUser.trim(), 'password': rawPassword}),
      ).timeout(
        const Duration(seconds: 4),
        onTimeout: () => http.post(
          Uri.parse('$backendUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': rawUser.trim(), 'password': rawPassword}),
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['token'] != null || data['user'] != null) {
          if (!mounted) return;
          await state.saveSession(data['token'] ?? "", data['user'] ?? {});
          return;
        }
      }

      // Mensaje de error genérico para no revelar si el usuario existe o no
      setState(() => _error = "Credenciales incorrectas. Verifique los datos ingresados.");
    } catch (_) {
      // Mensaje de error genérico ante fallas de conexión sin exponer detalles sensibles
      setState(() => _error = "Error al conectar con el servidor. Verifique su red.");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _authenticateBiometric() async {
    final localAuth = LocalAuthentication();
    try {
      final bool canAuthenticateWithBiometrics = await localAuth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await localAuth.isDeviceSupported();

      if (!canAuthenticate) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El dispositivo no cuenta con sensor biométrico configurado.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final bool didAuthenticate = await localAuth.authenticate(
        localizedReason: 'Escanea tu huella dactilar para acceder a la Wiki Elden Ring',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );

      if (didAuthenticate && mounted) {
        final state = Provider.of<EcosystemState>(context, listen: false);
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.fingerprint, color: Colors.white),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Autenticación biométrica exitosa. Acceso concedido al Sinluz.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.teal.shade700,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );

        await state.saveSession(
          'biometric_token_session_${DateTime.now().millisecondsSinceEpoch}',
          {
            'id': 100,
            'nombre': 'Santiago Martínez',
            'email': 'santimtzh@gmail.com',
            'role': 'user',
            'is_biometric': true,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = "Error en autenticación biométrica: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);

    return Scaffold(
      backgroundColor: state.scaffoldBgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // Botón sutil y disimulado para configuración de servidor sin invadir la pantalla
          IconButton(
            icon: Icon(Icons.tune, color: Colors.grey.shade600, size: 20),
            tooltip: 'Ajustes de servidor',
            onPressed: () => _showServerConfigDialog(context, state),
          ),
          const BatteryStatusWidget(),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.shield, size: 80, color: state.primaryAccent),
              const SizedBox(height: 16),
              Text(
                'AEGIS Wiki',
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: state.primaryAccent,
                ),
                textAlign: TextAlign.center,
              ),
              const Text(
                'Ecosistema Móvil y Sincronización',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9A2A2A).withValues(alpha: 0.3),
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

              // Campo de Usuario / Correo (máximo 3 caracteres)
              TextField(
                controller: _usernameController,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(maxUsernameLength),
                ],
                maxLength: maxUsernameLength,
                buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                decoration: InputDecoration(
                  labelText: 'Usuario / Correo Electrónico',
                  hintText: 'Ej. admin o usuario_prueba',
                  prefixIcon: const Icon(Icons.person),
                  border: const OutlineInputBorder(),
                  helperText: 'Máximo $maxUsernameLength caracteres',
                ),
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),

              // Campo de Contraseña (entre 8 y 12 caracteres)
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(maxPasswordLength),
                ],
                maxLength: maxPasswordLength,
                buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  hintText: 'Entre $minPasswordLength y $maxPasswordLength caracteres',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      size: 20,
                    ),
                    tooltip: _obscurePassword ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  border: const OutlineInputBorder(),
                  helperText: 'Entre $minPasswordLength y $maxPasswordLength caracteres',
                ),
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _isLoading ? null : _submit(),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: state.primaryAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.black)
                    : const Text('Iniciar Sesión', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _authenticateBiometric,
                icon: const Icon(Icons.fingerprint, size: 22),
                label: const Text('Acceso Rápido con Huella Dactilar', style: TextStyle(fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: state.primaryAccent,
                  side: BorderSide(color: state.primaryAccent, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Usa registro en la web o credenciales creadas.')),
                  );
                },
                style: TextButton.styleFrom(foregroundColor: state.primaryAccent),
                child: const Text('¿No tienes cuenta? Registrate en la web'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
