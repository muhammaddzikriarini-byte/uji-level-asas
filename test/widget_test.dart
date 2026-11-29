import 'package:flutter_test/flutter_test.dart';
import 'package:atk_store/main.dart';

void main() {
  testWidgets('ATK Store app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AtkStoreApp());

    expect(find.byType(AtkStoreApp), findsOneWidget);
  });
}
