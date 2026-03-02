import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aniink/app.dart';

void main() {
  testWidgets('AniInk app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: AniInkApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('AniInk'), findsOneWidget);
  });
}
