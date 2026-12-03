import 'package:flutter_test/flutter_test.dart';
import 'package:interactive_charts/interactive_charts.dart';

void main() {
  group('ChartController & SeriesHandle', () {
    test('setData sorts chronologically and update mutates or appends', () {
      final controller = ChartController();
      addTearDown(controller.dispose);

      final handle = controller.addSeries(
        const CandlestickSeries(id: 'btc'),
      );

      final t1 = ChartTime.dateTime(DateTime.utc(2026, 1, 1));
      final t2 = ChartTime.dateTime(DateTime.utc(2026, 1, 2));
      final t3 = ChartTime.dateTime(DateTime.utc(2026, 1, 3));

      handle.setData(<OhlcData>[
        OhlcData(time: t2, open: 10, high: 12, low: 9, close: 11),
        OhlcData(time: t1, open: 8, high: 10, low: 7, close: 10),
      ]);

      expect(handle.data.length, equals(2));
      expect(handle.data.first.time, equals(t1));

      // Update latest bar in-place
      handle.update(OhlcData(time: t2, open: 10, high: 15, low: 9, close: 14));
      expect(handle.data.length, equals(2));
      expect(handle.data.last.close, equals(14));

      // Append new bar
      handle.update(OhlcData(time: t3, open: 14, high: 16, low: 13, close: 15));
      expect(handle.data.length, equals(3));
      expect(controller.timeScale.barCount, equals(3));
    });

    test('supports generic numeric ChartTime keys', () {
      final controller = ChartController();
      addTearDown(controller.dispose);

      final line = controller.addSeries(const LineSeries(id: 'metric'));
      line.setData(const <SingleValueData>[
        SingleValueData(time: ChartTime.numeric(1, label: 'Q1'), value: 42),
        SingleValueData(time: ChartTime.numeric(2, label: 'Q2'), value: 58),
      ]);

      expect(line.data.first.time.formatLabel(), equals('Q1'));
      expect(line.latestValue, equals(58));
    });
  });
}
