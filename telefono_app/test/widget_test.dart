import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:elden_telefono_app/main.dart';

void main() {
  testWidgets('AegisApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => EcosystemState()),
        ],
        child: const AegisApp(),
      ),
    );

    // Verify AuthWrapper renders Login or main wrapper without crashing
    expect(find.byType(AegisApp), findsOneWidget);
  });
}
