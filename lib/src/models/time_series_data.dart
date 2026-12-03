import 'dart:ui' show Color;

/// A comparable horizontal coordinate key supporting both financial
/// [DateTime] timestamps and generic numeric values.
sealed class ChartTime implements Comparable<ChartTime> {
  const ChartTime();

  /// Creates a timestamp-based [ChartTime].
  const factory ChartTime.dateTime(DateTime dateTime) = DateTimeChartTime;

  /// Creates a numeric/logical [ChartTime] with an optional display [label].
  const factory ChartTime.numeric(double value, {String? label}) =
      NumericChartTime;

  /// Returns a compact human-readable label for axis and crosshair badges.
  String formatLabel({bool includeTime = false});
}

/// A [ChartTime] backed by a [DateTime].
final class DateTimeChartTime extends ChartTime {
  /// Creates a [DateTimeChartTime].
  const DateTimeChartTime(this.dateTime);

  /// The underlying timestamp.
  final DateTime dateTime;

  @override
  int compareTo(ChartTime other) {
    return switch (other) {
      DateTimeChartTime(:final dateTime) => this.dateTime.compareTo(dateTime),
      NumericChartTime(:final value) =>
        dateTime.millisecondsSinceEpoch.toDouble().compareTo(value),
    };
  }

  @override
  String formatLabel({bool includeTime = false}) {
    final y = dateTime.year.toString().padLeft(4, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    if (!includeTime &&
        dateTime.hour == 0 &&
        dateTime.minute == 0 &&
        dateTime.second == 0) {
      return '$y-$m-$d';
    }
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    return '$m-$d $hh:$mm';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateTimeChartTime && dateTime == other.dateTime;

  @override
  int get hashCode => dateTime.hashCode;

  @override
  String toString() => 'ChartTime.dateTime($dateTime)';
}

/// A [ChartTime] backed by a numeric value.
final class NumericChartTime extends ChartTime {
  /// Creates a [NumericChartTime].
  const NumericChartTime(this.value, {this.label});

  /// Numeric x-coordinate value.
  final double value;

  /// Optional display label for axes and crosshair badges.
  final String? label;

  @override
  int compareTo(ChartTime other) {
    return switch (other) {
      NumericChartTime(:final value) => this.value.compareTo(value),
      DateTimeChartTime(:final dateTime) =>
        value.compareTo(dateTime.millisecondsSinceEpoch.toDouble()),
    };
  }

  @override
  String formatLabel({bool includeTime = false}) {
    if (label != null) return label!;
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NumericChartTime && value == other.value && label == other.label;

  @override
  int get hashCode => Object.hash(value, label);

  @override
  String toString() => 'ChartTime.numeric($value, label: $label)';
}

/// Base entry representing a time slot with no plotted value (e.g. a market gap).
class WhitespaceData {
  /// Creates a [WhitespaceData] entry at [time].
  const WhitespaceData({required this.time});

  /// Horizontal time or logical key.
  final ChartTime time;
}

/// A single scalar value at [time], used by line, area, and baseline series.
class SingleValueData extends WhitespaceData {
  /// Creates a [SingleValueData] point.
  const SingleValueData({
    required super.time,
    required this.value,
  });

  /// Plotted y-axis value.
  final double value;
}

/// A scalar bar value with an optional per-bar [color] override.
class HistogramData extends SingleValueData {
  /// Creates a [HistogramData] point.
  const HistogramData({
    required super.time,
    required super.value,
    this.color,
  });

  /// Optional bar color override.
  final Color? color;
}

/// Open-High-Low-Close financial bar data at [time].
class OhlcData extends WhitespaceData {
  /// Creates an [OhlcData] bar.
  const OhlcData({
    required super.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });

  /// Opening price.
  final double open;

  /// Highest price in the interval.
  final double high;

  /// Lowest price in the interval.
  final double low;

  /// Closing price.
  final double close;

  /// Whether this bar closed at or above its open.
  bool get isUp => close >= open;
}

/// Vertical placement of a [SeriesMarker] relative to its bar.
enum MarkerPosition {
  /// Above the bar's high/value.
  aboveBar,

  /// Below the bar's low/value.
  belowBar,

  /// Centered on the bar's close/value.
  inBar,
}

/// Geometric shape of a [SeriesMarker].
enum MarkerShape {
  /// Filled circle.
  circle,

  /// Filled square.
  square,

  /// Upward-pointing triangle.
  arrowUp,

  /// Downward-pointing triangle.
  arrowDown,
}

/// Annotation marker attached to a specific bar [time] on a series.
class SeriesMarker {
  /// Creates a [SeriesMarker].
  const SeriesMarker({
    required this.time,
    required this.position,
    required this.shape,
    required this.color,
    this.text,
    this.size = 8.0,
  });

  /// Time key where the marker is anchored.
  final ChartTime time;

  /// Vertical placement relative to the bar.
  final MarkerPosition position;

  /// Shape drawn for the marker.
  final MarkerShape shape;

  /// Fill color of the marker.
  final Color color;

  /// Optional short label rendered next to the marker.
  final String? text;

  /// Marker size in logical pixels.
  final double size;
}

/// Stroke dash style for grid and price lines.
enum ChartLineStyle {
  /// Continuous solid line.
  solid,

  /// Evenly spaced dashes.
  dashed,

  /// Short dotted segments.
  dotted,
}

/// Horizontal reference line drawn across a pane at a fixed [price].
class PriceLineOptions {
  /// Creates a [PriceLineOptions].
  const PriceLineOptions({
    required this.price,
    this.color = const Color(0xFF2563EB),
    this.lineWidth = 1.0,
    this.lineStyle = ChartLineStyle.dashed,
    this.axisLabelVisible = true,
    this.title,
  });

  /// Price level where the horizontal line is drawn.
  final double price;

  /// Line and badge color.
  final Color color;

  /// Stroke width in logical pixels.
  final double lineWidth;

  /// Dash pattern of the line.
  final ChartLineStyle lineStyle;

  /// Whether to render a price badge on the price axis.
  final bool axisLabelVisible;

  /// Optional title drawn near the left edge of the line.
  final String? title;
}
