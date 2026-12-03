import 'package:flutter_test/flutter_test.dart';
import 'package:interactive_charts_example/main.dart';

void main() {
  testWidgets('Widgetbook app renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const InteractiveChartsWidgetbookApp());
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveChartsWidgetbookApp), findsOneWidget);
  });
}
