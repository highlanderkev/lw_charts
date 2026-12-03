# interactive_charts

A high-performance, zero-Material-dependency Flutter financial and time-series charting library inspired by [TradingView Lightweight Charts](https://github.com/tradingview/lightweight-charts).

## Features

- **Financial & Generic Time-Series**: `CandlestickSeries`, `BarSeries`, `LineSeries`, `AreaSeries`, `BaselineSeries`, and `HistogramSeries`, plus `WhitespaceData`, `SeriesMarker`, and `PriceLineOptions`.
- **Index-Based `TimeScale`**: Collapses market gaps naturally, supports `ChartTime.dateTime` and `ChartTime.numeric`, and culls rendering to the visible logical range (`O(visibleBars)`).
- **Auto-Scaling `PriceScale`**: Supports `normal`, `logarithmic`, and `percentage` modes, plus manual axis-drag scaling.
- **Multi-Pane & Streaming**: Synchronized panes (e.g. price + volume) via `ChartController` with `O(1)` live `update()` ticks.
- **Cross-Platform Gestures**: Mouse wheel zoom, hover crosshair, drag-to-pan, pinch-to-zoom, and double-tap `fitContent()`.

## Usage

```dart
import 'package:interactive_charts/interactive_charts.dart';

final controller = ChartController();
final candles = controller.addSeries(const CandlestickSeries(id: 'price'));
candles.setData([
  OhlcData(
    time: ChartTime.dateTime(DateTime.utc(2026, 1, 1)),
    open: 100,
    high: 106,
    low: 99,
    close: 104,
  ),
]);

InteractiveChart(
  controller: controller,
  theme: const InteractiveChartTheme.dark(),
)
```

## Development

```sh
flutter pub get
flutter analyze
flutter test
```
