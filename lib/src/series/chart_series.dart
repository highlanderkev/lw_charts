import 'dart:ui' show Color;

import '../models/time_series_data.dart';

/// Base configuration for a chart series.
sealed class SeriesDefinition<T extends WhitespaceData> {
  const SeriesDefinition({
    required this.id,
    this.paneIndex = 0,
    this.priceScaleId = 'right',
    this.visible = true,
    this.priceLineVisible = true,
    this.lastValueVisible = true,
    this.title,
  });

  /// Unique identifier for this series within a [ChartController].
  final String id;

  /// Zero-based pane index (`0` is the main top pane).
  final int paneIndex;

  /// Price scale identifier within the pane (e.g. `'right'` or `'left'`).
  final String priceScaleId;

  /// Whether the series is currently visible.
  final bool visible;

  /// Whether to draw a horizontal line at the latest visible value.
  final bool priceLineVisible;

  /// Whether to highlight the latest value on the price axis.
  final bool lastValueVisible;

  /// Optional display title for legends or tooltips.
  final String? title;
}

/// Continuous line series for [SingleValueData].
final class LineSeries extends SeriesDefinition<SingleValueData> {
  /// Creates a [LineSeries].
  const LineSeries({
    required super.id,
    super.paneIndex,
    super.priceScaleId,
    super.visible,
    super.priceLineVisible,
    super.lastValueVisible,
    super.title,
    this.color = const Color(0xFF2563EB),
    this.lineWidth = 2.0,
    this.lineStyle = ChartLineStyle.solid,
  });

  /// Line stroke color.
  final Color color;

  /// Stroke width in logical pixels.
  final double lineWidth;

  /// Stroke style.
  final ChartLineStyle lineStyle;
}

/// Line series with a vertical gradient fill underneath.
final class AreaSeries extends SeriesDefinition<SingleValueData> {
  /// Creates an [AreaSeries].
  const AreaSeries({
    required super.id,
    super.paneIndex,
    super.priceScaleId,
    super.visible,
    super.priceLineVisible,
    super.lastValueVisible,
    super.title,
    this.lineColor = const Color(0xFF2563EB),
    this.topColor = const Color(0x472563EB),
    this.bottomColor = const Color(0x052563EB),
    this.lineWidth = 2.0,
  });

  /// Top stroke color.
  final Color lineColor;

  /// Gradient color at the top of the area fill.
  final Color topColor;

  /// Gradient color at the bottom of the area fill.
  final Color bottomColor;

  /// Stroke width in logical pixels.
  final double lineWidth;
}

/// Line/area series split into two colors above and below [baseValue].
final class BaselineSeries extends SeriesDefinition<SingleValueData> {
  /// Creates a [BaselineSeries].
  const BaselineSeries({
    required super.id,
    required this.baseValue,
    super.paneIndex,
    super.priceScaleId,
    super.visible,
    super.priceLineVisible,
    super.lastValueVisible,
    super.title,
    this.topLineColor = const Color(0xFF16A34A),
    this.topFillColor = const Color(0x3816A34A),
    this.bottomLineColor = const Color(0xFFDC2626),
    this.bottomFillColor = const Color(0x38DC2626),
    this.lineWidth = 2.0,
  });

  /// Reference threshold separating positive and negative regions.
  final double baseValue;

  /// Stroke color above [baseValue].
  final Color topLineColor;

  /// Fill color above [baseValue].
  final Color topFillColor;

  /// Stroke color below [baseValue].
  final Color bottomLineColor;

  /// Fill color below [baseValue].
  final Color bottomFillColor;

  /// Stroke width in logical pixels.
  final double lineWidth;
}

/// Vertical column/histogram series (typically used for volume or MACD).
final class HistogramSeries extends SeriesDefinition<HistogramData> {
  /// Creates a [HistogramSeries].
  const HistogramSeries({
    required super.id,
    super.paneIndex,
    super.priceScaleId,
    super.visible,
    super.priceLineVisible = false,
    super.lastValueVisible = false,
    super.title,
    this.color = const Color(0xFF64748B),
    this.base = 0.0,
  });

  /// Default bar fill color when [HistogramData.color] is null.
  final Color color;

  /// Baseline value from which bars extend.
  final double base;
}

/// Financial OHLC candlestick series.
final class CandlestickSeries extends SeriesDefinition<OhlcData> {
  /// Creates a [CandlestickSeries].
  const CandlestickSeries({
    required super.id,
    super.paneIndex,
    super.priceScaleId,
    super.visible,
    super.priceLineVisible,
    super.lastValueVisible,
    super.title,
    this.upColor = const Color(0xFF16A34A),
    this.downColor = const Color(0xFFDC2626),
    this.wickUpColor,
    this.wickDownColor,
    this.borderUpColor,
    this.borderDownColor,
  });

  /// Body fill color when `close >= open`.
  final Color upColor;

  /// Body fill color when `close < open`.
  final Color downColor;

  /// Optional wick color override for up candles.
  final Color? wickUpColor;

  /// Optional wick color override for down candles.
  final Color? wickDownColor;

  /// Optional border color override for up candles.
  final Color? borderUpColor;

  /// Optional border color override for down candles.
  final Color? borderDownColor;
}

/// Financial OHLC tick bar series.
final class BarSeries extends SeriesDefinition<OhlcData> {
  /// Creates a [BarSeries].
  const BarSeries({
    required super.id,
    super.paneIndex,
    super.priceScaleId,
    super.visible,
    super.priceLineVisible,
    super.lastValueVisible,
    super.title,
    this.upColor = const Color(0xFF16A34A),
    this.downColor = const Color(0xFFDC2626),
    this.thinBars = true,
  });

  /// Color when `close >= open`.
  final Color upColor;

  /// Color when `close < open`.
  final Color downColor;

  /// Whether to use thin strokes when zoomed out.
  final bool thinBars;
}
