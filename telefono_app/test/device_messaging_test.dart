import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:elden_telefono_app/providers/ecosystem_state.dart';
import 'package:elden_telefono_app/widgets/device_messaging_card.dart';

void main() {
  Widget createTestWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EcosystemState()),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DeviceMessagingCard(),
          ),
        ),
      ),
    );
  }

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('1 y 3. Muestra nombres de ambos dispositivos y campo de texto para redaccion',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createTestWidget());

    // 1. Mostrar nombres de los dos dispositivos
    expect(find.text('Dispositivo A (Teléfono)'), findsWidgets);
    expect(find.text('Dispositivo B (Wearable)'), findsWidgets);

    // 3. Campo de texto para redacción
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('2. Permite seleccionar el dispositivo emisor de forma reactiva',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createTestWidget());

    final chipDispositivoB = find.widgetWithText(ChoiceChip, 'Dispositivo B');
    expect(chipDispositivoB, findsOneWidget);

    // Seleccionar Dispositivo B como emisor
    await tester.tap(chipDispositivoB);
    await tester.pump();

    // El placeholder del campo de texto debe reflejar el nuevo emisor
    expect(find.textContaining('desde Dispositivo B (Wearable)'), findsOneWidget);
  });

  testWidgets('6. Evita el envio de mensajes vacios o con solo espacios',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createTestWidget());

    final textField = find.byType(TextField);
    final transmitButton = find.widgetWithText(ElevatedButton, 'Transmitir');

    // Intentar enviar estando vacio
    await tester.tap(transmitButton);
    await tester.pump();

    // Debe mostrar SnackBar de error
    expect(find.text('Error: No se permite transmitir mensajes vacíos.'), findsOneWidget);

    // Intentar enviar con solo espacios en blanco
    await tester.enterText(textField, '    ');
    await tester.tap(transmitButton);
    await tester.pump();

    expect(find.text('Error: No se permite transmitir mensajes vacíos.'), findsOneWidget);
  });

  testWidgets('4, 5 y 7. Transmite mensaje, lo muestra en lista con emisor y genera notificacion visual',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createTestWidget());

    final textField = find.byType(TextField);
    final transmitButton = find.widgetWithText(ElevatedButton, 'Transmitir');

    // Redactar un comando de prueba
    await tester.enterText(textField, 'Comando: Sincronizar Runas');
    await tester.tap(transmitButton);
    await tester.pump();

    // 5. El mensaje debe aparecer en la lista de conversación con su emisor
    expect(find.text('Comando: Sincronizar Runas'), findsOneWidget);
    expect(find.text('Dispositivo A (Teléfono)'), findsWidgets);

    // 7. Notificación visual (SnackBar) confirmando la transmisión
    expect(
      find.textContaining('Transmisión exitosa: [Dispositivo A (Teléfono)] ➔ [Dispositivo B (Wearable)]'),
      findsOneWidget,
    );
  });
}
