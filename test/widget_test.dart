import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_swift/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('App load smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('LOCALESWIFT'), findsOneWidget);
  });
}
