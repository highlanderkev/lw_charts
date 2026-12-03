import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:interactive_charts/interactive_charts.dart';

/// Deterministic sample data generators for Widgetbook chart stories.
abstract final class SampleChartData {
  /// Generates [count] deterministic daily OHLC bars starting from 2026-01-01.
  static List<OhlcData> generateOhlcBars({
    int count = 120,
    int seed = 7,
    double startPrice = 142.0,
  }) {
    final rng = math.Random(seed);
    final start = DateTime.utc(2026, 1, 1);
    var price = startPrice;
    final result = <OhlcData>[];

    for (var i = 0; i < count; i++) {
      final delta = (rng.nextDouble() - 0.48) * 4.2;
      final open = price;
      final close = math.max(10.0, open + delta);
      final high = math.max(open, close) + rng.nextDouble() * 2.2;
      final low = math.max(1.0, math.min(open, close) - rng.nextDouble() * 2.2);
      result.add(
        OhlcData(
          time: ChartTime.dateTime(start.add(Duration(days: i))),
          open: open,
          high: high,
          low: low,
          close: close,
        ),
      );
      price = close;
    }
    return result;
  }

  /// Computes a simple moving average over [period] bars.
  static List<SingleValueData> computeSma(
    List<OhlcData> bars, {
    int period = 10,
  }) {
    final points = <SingleValueData>[];
    for (var i = period - 1; i < bars.length; i++) {
      var sum = 0.0;
      for (var j = i - (period - 1); j <= i; j++) {
        sum += bars[j].close;
      }
      points.add(SingleValueData(time: bars[i].time, value: sum / period));
    }
    return points;
  }

  /// Extracts closing prices from [bars] as [SingleValueData].
  static List<SingleValueData> closePrices(List<OhlcData> bars) {
    return bars
        .map((b) => SingleValueData(time: b.time, value: b.close))
        .toList(growable: false);
  }

  /// Generates colored volume histogram bars aligned with [bars].
  static List<HistogramData> generateVolume(
    List<OhlcData> bars, {
    int seed = 42,
  }) {
    final rng = math.Random(seed);
    return bars
        .map(
          (b) => HistogramData(
            time: b.time,
            value: 1000 + rng.nextDouble() * 4000,
            color: b.isUp ? const Color(0x8816A34A) : const Color(0x88DC2626),
          ),
        )
        .toList(growable: false);
  }

  /// Generates a zero-centered momentum oscillator series aligned with [bars].
  static List<SingleValueData> generateOscillator(List<OhlcData> bars) {
    return List<SingleValueData>.generate(bars.length, (i) {
      final wave = math.sin(i * 0.25) * 18.0 + math.cos(i * 0.11) * 9.0;
      return SingleValueData(time: bars[i].time, value: wave);
    }, growable: false);
  }
}
