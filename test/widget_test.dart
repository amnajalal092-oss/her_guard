
import 'package:flutter_test/flutter_test.dart';
import 'package:her_guard/main.dart';

void main() {
  testWidgets('HerGuard app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const HerGuardApp());

    expect(find.text('HerGuard'), findsOneWidget);
    expect(find.text('Safe. Heard. Protected.'), findsOneWidget);
    expect(find.text('Your Safety Tools'), findsOneWidget);
  });
}
