import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:elden_telefono_app/main.dart';

void main() {
  Widget createLoginWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EcosystemState()),
      ],
      child: const MaterialApp(
        home: LoginScreen(),
      ),
    );
  }

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('1 y 4. Muestra campos de usuario y contrasena oculta con boton de visibilidad',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createLoginWidget());

    // 1. Mostrar campos para usuario y contraseña
    expect(find.widgetWithText(TextField, 'Usuario / Correo Electrónico'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Contraseña'), findsOneWidget);

    // 4. Ocultar los caracteres de la contraseña
    final passwordFieldFinder = find.widgetWithText(TextField, 'Contraseña');
    final TextField passwordTextField = tester.widget(passwordFieldFinder);
    expect(passwordTextField.obscureText, isTrue);

    // Boton para alternar visibilidad
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();
    final TextField updatedPasswordTextField = tester.widget(passwordFieldFinder);
    expect(updatedPasswordTextField.obscureText, isFalse);
  });

  testWidgets('2. Rechazar usuario que contenga unicamente espacios o campos vacios',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createLoginWidget());

    final userField = find.widgetWithText(TextField, 'Usuario / Correo Electrónico');
    final passField = find.widgetWithText(TextField, 'Contraseña');
    final submitButton = find.widgetWithText(ElevatedButton, 'Iniciar Sesión');

    // Intentar con usuario compuesto solo de espacios
    await tester.enterText(userField, '     ');
    await tester.enterText(passField, '12345678');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pump();

    expect(find.text('Por favor complete todos los campos requeridos.'), findsOneWidget);
  });

  testWidgets('Rechazar contrasena con menos de ocho caracteres',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createLoginWidget());

    final userField = find.widgetWithText(TextField, 'Usuario / Correo Electrónico');
    final passField = find.widgetWithText(TextField, 'Contraseña');
    final submitButton = find.widgetWithText(ElevatedButton, 'Iniciar Sesión');

    await tester.enterText(userField, 'adm');
    await tester.enterText(passField, '12345'); // Menor a 8
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pump();

    expect(find.text('La contraseña debe tener entre 8 y 12 caracteres.'), findsOneWidget);
  });

  testWidgets('3. Respetar y limitar la longitud maxima permitida en los campos',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createLoginWidget());

    final userField = find.widgetWithText(TextField, 'Usuario / Correo Electrónico');
    final passField = find.widgetWithText(TextField, 'Contraseña');

    // Intentar ingresar texto largo
    final longUser = 'a' * 80;
    final longPass = 'b' * 100;
    await tester.enterText(userField, longUser);
    await tester.enterText(passField, longPass);
    await tester.pump();

    final TextField userWidget = tester.widget(userField);
    final TextField passWidget = tester.widget(passField);

    // Los inputFormatters limitan la entrada a maxUsernameLength (30) y maxPasswordLength (12)
    expect(userWidget.controller!.text.length, equals(30));
    expect(passWidget.controller!.text.length, equals(12));
  });

  testWidgets('7. Mostrar mensaje de acceso simulado al ingresar credenciales de prueba validas',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createLoginWidget());

    final userField = find.widgetWithText(TextField, 'Usuario / Correo Electrónico');
    final passField = find.widgetWithText(TextField, 'Contraseña');
    final submitButton = find.widgetWithText(ElevatedButton, 'Iniciar Sesión');

    // Credenciales de prueba (máximo 30 caracteres para usuario)
    await tester.enterText(userField, 'admin');
    await tester.enterText(passField, 'password123');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Verificar que se muestre el mensaje de acceso simulado
    expect(
      find.text('Acceso simulado: Inicio de sesión exitoso con credenciales de prueba.'),
      findsOneWidget,
    );
  });
}
