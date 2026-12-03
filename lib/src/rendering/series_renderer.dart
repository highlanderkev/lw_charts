import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../controller/chart_controller.dart';
import '../models/time_series_data.dart';
import '../scales/price_scale.dart';
import '../scales/time_scale.dart';
import '../series/chart_series.dart';

/// Draws a horizontal line with optional [ChartLineStyle] dash/dot pattern.
void drawStyledLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Paint paint,
  ChartLineStyle style,
) {
  if (style == ChartLineStyle.solid) {
    canvas.drawLine(start, end, paint);
    return;
  }

  final dashWidth = style == ChartLineStyle.dashed ? 5.0 : 2.0;
  final gapWidth = style == ChartLineStyle.dashed ? 4.0 : 3.0;
  final delta = end - start;
  final totalLength = delta.distance;
  if (totalLength <= 0) return;

  final dir = delta / totalLength;
  var distance = 0.0;
  while (distance < totalLength) {
    final segEnd = math.min(distance + dashWidth, totalLength);
    canvas.drawLine(start + dir * distance, start + dir * segEnd, paint);
    distance += dashWidth + gapWidth;
  }
}

/// Renders series data, price lines, and markers within the visible range.
class SeriesRenderer {
  const SeriesRenderer._();

  /// Paints [handle] onto [canvas] inside [plotRect] using [timeScale] and
  /// [priceScale], culled to [range].
  static void paintSeries({
    required Canvas canvas,
    required Rect plotRect,
    required SeriesHandle<WhitespaceData> handle,
    required TimeScale timeScale,
    required PriceScale priceScale,
    required LogicalRange range,
  }) {
    final def = handle.definition;
    if (!def.visible || handle.data.isEmpty) return;

    final from = range.from.clamp(0, handle.data.length - 1);
    final to = range.to.clamp(0, handle.data.length - 1);
    if (to < from) return;

    canvas.save();
    canvas.clipRect(plotRect);

    switch (def) {
      case LineSeries():
        _paintLine(canvas, handle.data, def, timeScale, priceScale, from, to);
      case AreaSeries():
        _paintArea(
          canvas,
          plotRect,
          handle.data,
          def,
          timeScale,
          priceScale,
          from,
          to,
        );
      case BaselineSeries():
        _paintBaseline(
          canvas,
          plotRect,
          handle.data,
          def,
          timeScale,
          priceScale,
          from,
          to,
        );
      case HistogramSeries():
        _paintHistogram(
          canvas,
          handle.data,
          def,
          timeScale,
          priceScale,
          from,
          to,
        );
      case CandlestickSeries():
        _paintCandlesticks(
          canvas,
          handle.data,
          def,
          timeScale,
          priceScale,
          from,
          to,
        );
      case BarSeries():
        _paintBars(canvas, handle.data, def, timeScale, priceScale, from, to);
    }

    _paintPriceLines(canvas, plotRect, handle, priceScale);
    _paintMarkers(canvas, handle, timeScale, priceScale, from, to);

    canvas.restore();
  }

  static void _paintLine(
    Canvas canvas,
    List<WhitespaceData> data,
    LineSeries def,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    final path = _buildLinePath(data, timeScale, priceScale, from, to);
    if (path == null) return;

    final paint = Paint()
      ..color = def.color
      ..strokeWidth = def.lineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  static void _paintArea(
    Canvas canvas,
    Rect plotRect,
    List<WhitespaceData> data,
    AreaSeries def,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    final path = _buildLinePath(data, timeScale, priceScale, from, to);
    if (path == null) return;

    final firstX = timeScale.indexToCoordinate(from.toDouble());
    final lastX = timeScale.indexToCoordinate(to.toDouble());
    final fillPath = Path.from(path)
      ..lineTo(lastX, plotRect.bottom)
      ..lineTo(firstX, plotRect.bottom)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[def.topColor, def.bottomColor],
      ).createShader(plotRect);

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = def.lineColor
      ..strokeWidth = def.lineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, strokePaint);
  }

  static void _paintBaseline(
    Canvas canvas,
    Rect plotRect,
    List<WhitespaceData> data,
    BaselineSeries def,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    final path = _buildLinePath(data, timeScale, priceScale, from, to);
    if (path == null) return;

    final baseY = priceScale
        .priceToCoordinate(def.baseValue)
        .clamp(plotRect.top, plotRect.bottom);
    final firstX = timeScale.indexToCoordinate(from.toDouble());
    final lastX = timeScale.indexToCoordinate(to.toDouble());
    final fillPath = Path.from(path)
      ..lineTo(lastX, baseY)
      ..lineTo(firstX, baseY)
      ..close();

    // Top half (above baseline)
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(plotRect.left, plotRect.top, plotRect.right, baseY),
    );
    canvas.drawPath(fillPath, Paint()..color = def.topFillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = def.topLineColor
        ..strokeWidth = def.lineWidth
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();

    // Bottom half (below baseline)
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(plotRect.left, baseY, plotRect.right, plotRect.bottom),
    );
    canvas.drawPath(fillPath, Paint()..color = def.bottomFillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = def.bottomLineColor
        ..strokeWidth = def.lineWidth
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();
  }

  static void _paintHistogram(
    Canvas canvas,
    List<WhitespaceData> data,
    HistogramSeries def,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    final baseY = priceScale.priceToCoordinate(def.base);
    final barWidth = math.max(1.0, timeScale.barSpacing * 0.72);
    final halfWidth = barWidth * 0.5;
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = from; i <= to; i++) {
      final item = data[i];
      if (item is! SingleValueData) continue;
      final x = timeScale.indexToCoordinate(i.toDouble());
      final y = priceScale.priceToCoordinate(item.value);
      paint.color = item is HistogramData
          ? (item.color ?? def.color)
          : def.color;

      final top = math.min(y, baseY);
      final bottom = math.max(y, baseY);
      canvas.drawRect(
        Rect.fromLTRB(
          x - halfWidth,
          top,
          x + halfWidth,
          math.max(top + 1, bottom),
        ),
        paint,
      );
    }
  }

  static void _paintCandlesticks(
    Canvas canvas,
    List<WhitespaceData> data,
    CandlestickSeries def,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    final spacing = timeScale.barSpacing;
    final bodyWidth = math.max(1.0, spacing * 0.68);
    final halfBody = bodyWidth * 0.5;
    final wickWidth = math.max(1.0, math.min(1.5, spacing * 0.15));

    final wickPaint = Paint()..strokeWidth = wickWidth;
    final bodyPaint = Paint()..style = PaintingStyle.fill;

    for (var i = from; i <= to; i++) {
      final item = data[i];
      if (item is! OhlcData) continue;

      final x = timeScale.indexToCoordinate(i.toDouble());
      final yOpen = priceScale.priceToCoordinate(item.open);
      final yClose = priceScale.priceToCoordinate(item.close);
      final yHigh = priceScale.priceToCoordinate(item.high);
      final yLow = priceScale.priceToCoordinate(item.low);

      final isUp = item.isUp;
      final fillColor = isUp ? def.upColor : def.downColor;
      wickPaint.color = isUp
          ? (def.wickUpColor ?? fillColor)
          : (def.wickDownColor ?? fillColor);
      bodyPaint.color = fillColor;

      canvas.drawLine(Offset(x, yHigh), Offset(x, yLow), wickPaint);

      final top = math.min(yOpen, yClose);
      final bottom = math.max(yOpen, yClose);
      final rect = Rect.fromLTRB(
        x - halfBody,
        top,
        x + halfBody,
        math.max(top + 1.0, bottom),
      );
      canvas.drawRect(rect, bodyPaint);
    }
  }

  static void _paintBars(
    Canvas canvas,
    List<WhitespaceData> data,
    BarSeries def,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    final spacing = timeScale.barSpacing;
    final tickWidth = math.max(1.5, spacing * 0.35);
    final paint = Paint()
      ..strokeWidth = def.thinBars ? math.max(1.0, spacing * 0.14) : 1.5;

    for (var i = from; i <= to; i++) {
      final item = data[i];
      if (item is! OhlcData) continue;

      final x = timeScale.indexToCoordinate(i.toDouble());
      final yOpen = priceScale.priceToCoordinate(item.open);
      final yClose = priceScale.priceToCoordinate(item.close);
      final yHigh = priceScale.priceToCoordinate(item.high);
      final yLow = priceScale.priceToCoordinate(item.low);

      paint.color = item.isUp ? def.upColor : def.downColor;
      canvas.drawLine(Offset(x, yHigh), Offset(x, yLow), paint);
      canvas.drawLine(Offset(x - tickWidth, yOpen), Offset(x, yOpen), paint);
      canvas.drawLine(Offset(x, yClose), Offset(x + tickWidth, yClose), paint);
    }
  }

  static void _paintPriceLines(
    Canvas canvas,
    Rect plotRect,
    SeriesHandle<WhitespaceData> handle,
    PriceScale priceScale,
  ) {
    for (final line in handle.priceLines) {
      final y = priceScale.priceToCoordinate(line.price);
      if (y < plotRect.top || y > plotRect.bottom) continue;
      final paint = Paint()
        ..color = line.color
        ..strokeWidth = line.lineWidth;
      drawStyledLine(
        canvas,
        Offset(plotRect.left, y),
        Offset(plotRect.right, y),
        paint,
        line.lineStyle,
      );
    }

    if (handle.definition.priceLineVisible) {
      final latest = handle.latestValue;
      if (latest != null) {
        final y = priceScale.priceToCoordinate(latest);
        if (y >= plotRect.top && y <= plotRect.bottom) {
          final color = _seriesAccentColor(handle.definition);
          drawStyledLine(
            canvas,
            Offset(plotRect.left, y),
            Offset(plotRect.right, y),
            Paint()
              ..color = color.withValues(alpha: 0.7)
              ..strokeWidth = 1.0,
            ChartLineStyle.dotted,
          );
        }
      }
    }
  }

  static void _paintMarkers(
    Canvas canvas,
    SeriesHandle<WhitespaceData> handle,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    if (handle.markers.isEmpty) return;

    for (final marker in handle.markers) {
      final idx = _findTimeIndex(handle.data, marker.time, from, to);
      if (idx == null) continue;
      final item = handle.data[idx];
      final x = timeScale.indexToCoordinate(idx.toDouble());

      final double anchorPrice;
      final double yOffset;
      switch (marker.position) {
        case MarkerPosition.aboveBar:
          anchorPrice = item is OhlcData
              ? item.high
              : (item is SingleValueData ? item.value : 0);
          yOffset = -marker.size - 4;
        case MarkerPosition.belowBar:
          anchorPrice = item is OhlcData
              ? item.low
              : (item is SingleValueData ? item.value : 0);
          yOffset = marker.size + 4;
        case MarkerPosition.inBar:
          anchorPrice = item is OhlcData
              ? item.close
              : (item is SingleValueData ? item.value : 0);
          yOffset = 0;
      }

      final y = priceScale.priceToCoordinate(anchorPrice) + yOffset;
      final paint = Paint()..color = marker.color;
      final r = marker.size * 0.5;

      switch (marker.shape) {
        case MarkerShape.circle:
          canvas.drawCircle(Offset(x, y), r, paint);
        case MarkerShape.square:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(x, y),
              width: marker.size,
              height: marker.size,
            ),
            paint,
          );
        case MarkerShape.arrowUp:
          final p = Path()
            ..moveTo(x, y - r)
            ..lineTo(x + r, y + r)
            ..lineTo(x - r, y + r)
            ..close();
          canvas.drawPath(p, paint);
        case MarkerShape.arrowDown:
          final p = Path()
            ..moveTo(x, y + r)
            ..lineTo(x + r, y - r)
            ..lineTo(x - r, y - r)
            ..close();
          canvas.drawPath(p, paint);
      }
    }
  }

  static int? _findTimeIndex(
    List<WhitespaceData> data,
    ChartTime target,
    int from,
    int to,
  ) {
    var lo = from;
    var hi = to;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final cmp = data[mid].time.compareTo(target);
      if (cmp == 0) return mid;
      if (cmp < 0) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return null;
  }

  static Path? _buildLinePath(
    List<WhitespaceData> data,
    TimeScale timeScale,
    PriceScale priceScale,
    int from,
    int to,
  ) {
    final path = Path();
    var hasStarted = false;

    for (var i = from; i <= to; i++) {
      final item = data[i];
      if (item is! SingleValueData) {
        hasStarted = false;
        continue;
      }
      final x = timeScale.indexToCoordinate(i.toDouble());
      final y = priceScale.priceToCoordinate(item.value);
      if (!hasStarted) {
        path.moveTo(x, y);
        hasStarted = true;
      } else {
        path.lineTo(x, y);
      }
    }
    return path.getBounds().isEmpty && !hasStarted ? null : path;
  }

  static Color _seriesAccentColor(SeriesDefinition<WhitespaceData> def) {
    return switch (def) {
      LineSeries(:final color) => color,
      AreaSeries(:final lineColor) => lineColor,
      BaselineSeries(:final topLineColor) => topLineColor,
      HistogramSeries(:final color) => color,
      CandlestickSeries(:final upColor) => upColor,
      BarSeries(:final upColor) => upColor,
    };
  }
}
