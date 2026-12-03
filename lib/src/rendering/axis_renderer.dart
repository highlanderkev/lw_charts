import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../controller/chart_controller.dart';
import '../models/time_series_data.dart';
import '../scales/price_scale.dart';
import '../scales/time_scale.dart';
import '../theme/chart_theme.dart';
import 'series_renderer.dart';

/// Renders background grid, price axis, time axis, and crosshair overlays.
class AxisRenderer {
  const AxisRenderer._();

  /// Paints horizontal and vertical grid lines inside [plotRect].
  static void paintGrid({
    required Canvas canvas,
    required Rect plotRect,
    required PriceScale priceScale,
    required TimeScale timeScale,
    required LogicalRange? range,
    required InteractiveChartTheme theme,
  }) {
    final paint = Paint()
      ..color = theme.gridColor
      ..strokeWidth = 1.0;

    final priceTicks = priceScale.generateTicks(
      targetCount: math.max(3, (plotRect.height / 48).floor()),
    );
    for (final tick in priceTicks) {
      final y = priceScale.priceToCoordinate(tick);
      if (y >= plotRect.top && y <= plotRect.bottom) {
        canvas.drawLine(
          Offset(plotRect.left, y),
          Offset(plotRect.right, y),
          paint,
        );
      }
    }

    if (range != null) {
      final step = _computeTimeTickStep(timeScale.barSpacing);
      final firstTick = (range.from / step).ceil() * step;
      for (var i = firstTick; i <= range.to; i += step) {
        final x = timeScale.indexToCoordinate(i.toDouble());
        if (x >= plotRect.left && x <= plotRect.right) {
          canvas.drawLine(
            Offset(x, plotRect.top),
            Offset(x, plotRect.bottom),
            paint,
          );
        }
      }
    }
  }

  /// Paints the price axis labels and crosshair price badge inside [axisRect].
  static void paintPriceAxis({
    required Canvas canvas,
    required Rect axisRect,
    required PriceScale priceScale,
    required InteractiveChartTheme theme,
    required double? crosshairPrice,
  }) {
    canvas.save();
    canvas.clipRect(axisRect);

    // Axis border
    canvas.drawLine(
      Offset(axisRect.left, axisRect.top),
      Offset(axisRect.left, axisRect.bottom),
      Paint()
        ..color = theme.borderColor
        ..strokeWidth = 1.0,
    );

    final ticks = priceScale.generateTicks(
      targetCount: math.max(3, (axisRect.height / 48).floor()),
    );
    for (final tick in ticks) {
      final y = axisRect.top + priceScale.priceToCoordinate(tick);
      if (y < axisRect.top + 8 || y > axisRect.bottom - 8) continue;

      final tp = TextPainter(
        text: TextSpan(
          text: priceScale.formatPrice(tick),
          style: theme.axisLabelStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(axisRect.left + 8, y - tp.height * 0.5));
    }

    if (crosshairPrice != null) {
      final y = axisRect.top + priceScale.priceToCoordinate(crosshairPrice);
      if (y >= axisRect.top && y <= axisRect.bottom) {
        _paintBadge(
          canvas: canvas,
          text: priceScale.formatPrice(crosshairPrice),
          style: theme.crosshairLabelStyle,
          backgroundColor: theme.crosshairLabelBackgroundColor,
          rect: Rect.fromLTWH(
            axisRect.left + 2,
            (y - 10).clamp(
              axisRect.top,
              math.max(axisRect.top, axisRect.bottom - 20),
            ),
            axisRect.width - 4,
            20,
          ),
        );
      }
    }

    canvas.restore();
  }

  /// Paints the bottom time axis labels and crosshair time badge inside [axisRect].
  static void paintTimeAxis({
    required Canvas canvas,
    required Rect axisRect,
    required TimeScale timeScale,
    required List<WhitespaceData> referenceData,
    required LogicalRange? range,
    required InteractiveChartTheme theme,
    required CrosshairEvent? crosshair,
  }) {
    canvas.save();
    canvas.clipRect(axisRect);

    canvas.drawLine(
      Offset(axisRect.left, axisRect.top),
      Offset(axisRect.right, axisRect.top),
      Paint()
        ..color = theme.borderColor
        ..strokeWidth = 1.0,
    );

    if (range != null && referenceData.isNotEmpty) {
      final step = _computeTimeTickStep(timeScale.barSpacing);
      final firstTick = (range.from / step).ceil() * step;
      for (var i = firstTick; i <= range.to; i += step) {
        if (i < 0 || i >= referenceData.length) continue;
        final x = timeScale.indexToCoordinate(i.toDouble());
        if (x < axisRect.left || x > axisRect.right) continue;

        final label = referenceData[i].time.formatLabel();
        final tp = TextPainter(
          text: TextSpan(text: label, style: theme.axisLabelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            (x - tp.width * 0.5).clamp(
              axisRect.left,
              axisRect.right - tp.width,
            ),
            axisRect.top + (axisRect.height - tp.height) * 0.5,
          ),
        );
      }
    }

    if (crosshair?.barIndex != null && crosshair?.time != null) {
      final x = timeScale.indexToCoordinate(crosshair!.barIndex!.toDouble());
      if (x >= axisRect.left && x <= axisRect.right) {
        final label = crosshair.time!.formatLabel(includeTime: true);
        final tp = TextPainter(
          text: TextSpan(text: label, style: theme.crosshairLabelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final badgeWidth = tp.width + 12;
        final left = (x - badgeWidth * 0.5).clamp(
          axisRect.left,
          math.max(axisRect.left, axisRect.right - badgeWidth),
        );
        _paintBadge(
          canvas: canvas,
          text: label,
          style: theme.crosshairLabelStyle,
          backgroundColor: theme.crosshairLabelBackgroundColor,
          rect: Rect.fromLTWH(
            left.toDouble(),
            axisRect.top + 2,
            badgeWidth,
            axisRect.height - 4,
          ),
        );
      }
    }

    canvas.restore();
  }

  /// Paints vertical and horizontal crosshair lines inside [plotRect].
  static void paintCrosshair({
    required Canvas canvas,
    required Rect plotRect,
    required TimeScale timeScale,
    required CrosshairEvent crosshair,
    required bool isActivePane,
    required InteractiveChartTheme theme,
  }) {
    final x = crosshair.barIndex != null
        ? timeScale.indexToCoordinate(crosshair.barIndex!.toDouble())
        : crosshair.localPosition.dx;

    final paint = Paint()
      ..color = theme.crosshairColor
      ..strokeWidth = 1.0;

    if (x >= plotRect.left && x <= plotRect.right) {
      drawStyledLine(
        canvas,
        Offset(x, plotRect.top),
        Offset(x, plotRect.bottom),
        paint,
        ChartLineStyle.dashed,
      );
    }

    if (isActivePane) {
      final y = crosshair.localPosition.dy.clamp(plotRect.top, plotRect.bottom);
      drawStyledLine(
        canvas,
        Offset(plotRect.left, y),
        Offset(plotRect.right, y),
        paint,
        ChartLineStyle.dashed,
      );
    }
  }

  static void _paintBadge({
    required Canvas canvas,
    required String text,
    required TextStyle style,
    required Color backgroundColor,
    required Rect rect,
  }) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()..color = backgroundColor,
    );
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(
        rect.left + (rect.width - tp.width) * 0.5,
        rect.top + (rect.height - tp.height) * 0.5,
      ),
    );
  }

  static int _computeTimeTickStep(double barSpacing) {
    const minLabelSpacingPx = 84.0;
    return math.max(1, (minLabelSpacingPx / math.max(1.0, barSpacing)).ceil());
  }
}
