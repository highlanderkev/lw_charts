import 'package:flutter_test/flutter_test.dart';
import 'package:interactive_charts/interactive_charts.dart';

void main() {
  group('TimeScale', () {
    test('indexToCoordinate and coordinateToIndex round-trip', () {
      final ts = TimeScale(barSpacing: 10, rightOffset: 2);
      ts.updateMetrics(width: 400, barCount: 50);

      for (var i = 0; i < 50; i += 7) {
        final x = ts.indexToCoordinate(i.toDouble());
        expect(ts.coordinateToIndex(x), closeTo(i.toDouble(), 1e-9));
      }
    });

    test('zoomAtCoordinate keeps anchor index at the same x coordinate', () {
      final ts = TimeScale(barSpacing: 10, rightOffset: 2);
      ts.updateMetrics(width: 500, barCount: 100);

      const anchorX = 250.0;
      final beforeIdx = ts.coordinateToIndex(anchorX);
      ts.zoomAtCoordinate(1.5, anchorX);
      final afterIdx = ts.coordinateToIndex(anchorX);

      expect(afterIdx, closeTo(beforeIdx, 1e-6));
    });

    test('visibleLogicalRange clamps to valid bar indices', () {
      final ts = TimeScale(barSpacing: 10, rightOffset: 0);
      ts.updateMetrics(width: 100, barCount: 30);

      final range = ts.visibleLogicalRange(overscan: 0);
      expect(range, isNotNull);
      expect(range!.from, greaterThanOrEqualTo(0));
      expect(range.to, lessThan(30));
    });
  });

  group('PriceScale', () {
    test('normal and logarithmic priceToCoordinate round-trip', () {
      for (final mode in <PriceScaleMode>[
        PriceScaleMode.normal,
        PriceScaleMode.logarithmic,
      ]) {
        final ps = PriceScale(mode: mode, autoScale: false);
        ps.updateMetrics(height: 200);
        ps.setManualRange(const PriceRange(min: 10, max: 110));

        final y = ps.priceToCoordinate(55);
        expect(ps.coordinateToPrice(y), closeTo(55, 1e-6));
      }
    });

    test('generateTicks returns nicely spaced values within range', () {
      final ps = PriceScale();
      ps.updateMetrics(
        height: 240,
        dataRange: const PriceRange(min: 100, max: 200),
      );

      final ticks = ps.generateTicks(targetCount: 5);
      expect(ticks, isNotEmpty);
      for (final t in ticks) {
        expect(t, greaterThanOrEqualTo(ps.range.min));
        expect(t, lessThanOrEqualTo(ps.range.max));
      }
    });
  });
}
