## 0.1.0

- Implemented Lightweight Charts–inspired architecture:
  - `ChartTime` (`DateTime` & numeric keys), `WhitespaceData`, `SingleValueData`, `HistogramData`, `OhlcData`, `SeriesMarker`, and `PriceLineOptions`.
  - `TimeScale` and `PriceScale` (`normal`, `logarithmic`, `percentage`) with visible-range culling.
  - `ChartController` and `SeriesHandle<T>` with `setData` and `O(1)` `update` streaming.
  - `CandlestickSeries`, `BarSeries`, `LineSeries`, `AreaSeries`, `BaselineSeries`, and `HistogramSeries` renderers.
  - Multi-pane `InteractiveChart` widget with desktop/web and mobile gestures and light/dark `InteractiveChartTheme` presets.
