import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interactive_charts/interactive_charts.dart';

void main() {
  group('InteractiveChart', () {
    testWidgets('renders multi-pane chart and updates crosshair on tap', (
      tester,
    ) async {
      final controller = ChartController();
      addTearDown(controller.dispose);

      final candles = controller.addSeries(
        const CandlestickSeries(id: 'candles'),
      );
      final vol = controller.addSeries(
        const HistogramSeries(id: 'vol', paneIndex: 1),
      );

      final start = DateTime.utc(2026, 1, 1);
      candles.setData(
        List<OhlcData>.generate(
          20,
          (i) => OhlcData(
            time: ChartTime.dateTime(start.add(Duration(days: i))),
            open: 100 + i.toDouble(),
            high: 105 + i.toDouble(),
            low: 98 + i.toDouble(),
            close: 103 + i.toDouble(),
          ),
        ),
      );
      vol.setData(
        List<HistogramData>.generate(
          20,
          (i) => HistogramData(
            time: ChartTime.dateTime(start.add(Duration(days: i))),
            value: 500 + i * 25.0,
          ),
        ),
      );

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 480,
              height: 320,
              child: InteractiveChart(
                controller: controller,
                theme: const InteractiveChartTheme.dark(),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(InteractiveChart), findsOneWidget);

      await tester.tapAt(tester.getCenter(find.byType(InteractiveChart)));
      await tester.pumpAndSettle();

      expect(controller.crosshair.value, isNotNull);
      expect(controller.crosshair.value!.barIndex, isNotNull);
      expect(
        controller.crosshair.value!.seriesData['candles'],
        isA<OhlcData>(),
      );
    });

    testWidgets('renders cleanly with empty controller', (tester) async {
      final controller = ChartController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 320,
            height: 200,
            child: InteractiveChart(controller: controller),
          ),
        ),
      );

      expect(find.byType(InteractiveChart), findsOneWidget);
    });
  });
}
