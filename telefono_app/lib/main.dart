import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/ecosystem_state.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';

// Exportaciones para compatibilidad y conveniencia de imports
export 'constants.dart';
export 'providers/ecosystem_state.dart';
export 'screens/dashboard_screen.dart';
export 'screens/login_screen.dart';
export 'screens/catalog_tab.dart';
export 'screens/wearable_tab.dart';
export 'widgets/battery_status_widget.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EcosystemState()),
      ],
      child: const AegisApp(),
    ),
  );
}

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);

    // Paleta de Color Dinamica Ultra Evidente: Oro Erdtree vs Naranja Ascua Vivo y OLED Puro
    final primaryAccent = state.primaryAccent;
    final scaffoldBg = state.scaffoldBgColor;

    return MaterialApp(
      title: 'AEGIS Wiki Mobile',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: scaffoldBg,
        primaryColor: primaryAccent,
        appBarTheme: AppBarTheme(
          backgroundColor: state.appBarBgColor,
          elevation: 0,
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: state.bottomBarBgColor,
          selectedItemColor: state.primaryAccent,
          unselectedItemColor: Colors.grey,
        ),
        cardTheme: CardThemeData(
          color: state.surfaceCardBg,
        ),
        colorScheme: ColorScheme.dark(
          primary: primaryAccent,
          secondary: state.secondaryAccent,
          surface: state.surfaceCardBg,
          error: const Color(0xFF9A2A2A),
        ),
        fontFamily: 'Inter',
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);
    return state.isAuthenticated ? const DashboardScreen() : const LoginScreen();
  }
}
