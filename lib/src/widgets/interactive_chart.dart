import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../controller/chart_controller.dart';
import '../models/time_series_data.dart';
import '../rendering/axis_renderer.dart';
import '../rendering/series_renderer.dart';
import '../theme/chart_theme.dart';

/// Builder signature for an optional overlay legend/OHLC readout widget.
typedef ChartLegendBuilder = Widget Function(
  BuildContext context,
  CrosshairEvent? crosshair,
);

/// An interactive multi-pane financial and time-series chart widget.
class InteractiveChart extends StatefulWidget {
  /// Creates an [InteractiveChart] driven by [controller].
  const InteractiveChart({
    required this.controller,
    super.key,
    this.theme,
    this.paneRatios,
    this.showGrid = true,
    this.legendBuilder,
  });

  /// Imperative controller managing series, scales, and crosshair state.
  final ChartController controller;

  /// Optional theme override; falls back to [InteractiveChartTheme.of].
  final InteractiveChartTheme? theme;

  /// Optional relative height weights for each pane (e.g. `[0.75, 0.25]`).
  final List<double>? paneRatios;

  /// Whether to paint background grid lines.
  final bool showGrid;

  /// Optional top-left overlay legend builder reacting to crosshair moves.
  final ChartLegendBuilder? legendBuilder;

  @override
  State<InteractiveChart> createState() => _InteractiveChartState();
}

class _InteractiveChartState extends State<InteractiveChart> {
  double _lastScale = 1.0;
  Offset? _lastFocalPoint;
  bool _draggingPriceAxis = false;
  int _activeAxisPane = 0;

  void _handlePointerSignal(PointerSignalEvent event, double plotWidth) {
    if (event is PointerScrollEvent) {
      final dy = event.scrollDelta.dy;
      if (dy == 0) return;
      final factor = math.exp(-dy * 0.002);
      final anchorX = event.localPosition.dx.clamp(0.0, plotWidth);
      widget.controller.zoomAtCoordinate(factor, anchorX);
    }
  }

  void _handleScaleStart(
    ScaleStartDetails details,
    List<Rect> paneRects,
    double plotWidth,
  ) {
    _lastScale = 1.0;
    _lastFocalPoint = details.localFocalPoint;
    _draggingPriceAxis = details.localFocalPoint.dx > plotWidth;
    _activeAxisPane = _paneAtY(details.localFocalPoint.dy, paneRects);
  }

  void _handleScaleUpdate(ScaleUpdateDetails details, double plotWidth) {
    final focal = details.localFocalPoint;
    final prev = _lastFocalPoint ?? focal;
    final delta = focal - prev;
    _lastFocalPoint = focal;

    if (_draggingPriceAxis) {
      final scale = widget.controller.priceScaleForPane(_activeAxisPane);
      scale.scaleByFactor(math.exp(delta.dy * 0.005));
      setState(() {});
      return;
    }

    if ((details.scale - 1.0).abs() > 0.001) {
      final factor = details.scale / _lastScale;
      _lastScale = details.scale;
      widget.controller.zoomAtCoordinate(
        factor,
        focal.dx.clamp(0.0, plotWidth),
      );
    }

    if (delta.dx != 0) {
      widget.controller.scrollByPixels(delta.dx);
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _lastScale = 1.0;
    _lastFocalPoint = null;
    _draggingPriceAxis = false;
  }

  void _handleHoverOrTap(
    Offset localPosition,
    List<Rect> paneRects,
    double plotWidth,
  ) {
    if (localPosition.dx > plotWidth) {
      widget.controller.clearCrosshair();
      return;
    }
    final paneIndex = _paneAtY(localPosition.dy, paneRects);
    final paneRect = paneRects[paneIndex];
    widget.controller.updateCrosshair(
      paneIndex: paneIndex,
      localPosition: Offset(
        localPosition.dx.clamp(0.0, plotWidth),
        (localPosition.dy - paneRect.top).clamp(0.0, paneRect.height),
      ),
    );
  }

  int _paneAtY(double y, List<Rect> paneRects) {
    for (var i = 0; i < paneRects.length; i++) {
      if (y <= paneRects[i].bottom) return i;
    }
    return math.max(0, paneRects.length - 1);
  }

  List<Rect> _computePaneRects(Size size, InteractiveChartTheme theme) {
    final paneCount = widget.controller.paneCount;
    final plotWidth = math.max(1.0, size.width - theme.priceAxisWidth);
    final totalHeight = math.max(1.0, size.height - theme.timeAxisHeight);

    final weights = List<double>.generate(paneCount, (i) {
      if (widget.paneRatios != null && i < widget.paneRatios!.length) {
        return math.max(0.05, widget.paneRatios![i]);
      }
      if (paneCount == 2) return i == 0 ? 0.72 : 0.28;
      return 1.0 / paneCount;
    });
    final totalWeight = weights.fold<double>(0, (a, b) => a + b);

    final rects = <Rect>[];
    var top = 0.0;
    for (var i = 0; i < paneCount; i++) {
      final h = totalHeight * (weights[i] / totalWeight);
      rects.add(Rect.fromLTWH(0, top, plotWidth, h));
      top += h;
    }
    return rects;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? InteractiveChartTheme.of(context);

    return ColoredBox(
      color: theme.backgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 400,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 280,
          );

          return ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[
              widget.controller,
              widget.controller.crosshair,
            ]),
            builder: (context, _) {
              final paneRects = _computePaneRects(size, theme);
              final plotWidth = paneRects.first.width;
              widget.controller.timeScale.updateMetrics(width: plotWidth);
              for (var i = 0; i < paneRects.length; i++) {
                widget.controller
                    .priceScaleForPane(i)
                    .updateMetrics(height: paneRects[i].height);
              }
              widget.controller.syncPaneScales();

              final crosshair = widget.controller.crosshair.value;

              return Listener(
                onPointerDown: (e) =>
                    _handleHoverOrTap(e.localPosition, paneRects, plotWidth),
                onPointerSignal: (e) => _handlePointerSignal(e, plotWidth),
                child: MouseRegion(
                  onHover: (e) =>
                      _handleHoverOrTap(e.localPosition, paneRects, plotWidth),
                  onExit: (_) => widget.controller.clearCrosshair(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onLongPressMoveUpdate: (d) => _handleHoverOrTap(
                      d.localPosition,
                      paneRects,
                      plotWidth,
                    ),
                    onDoubleTapDown: (d) {
                      if (d.localPosition.dx > plotWidth) {
                        final pane = _paneAtY(d.localPosition.dy, paneRects);
                        widget.controller.priceScaleForPane(pane).autoScale =
                            true;
                        setState(() {});
                      } else {
                        widget.controller.fitContent();
                      }
                    },
                    onScaleStart: (d) =>
                        _handleScaleStart(d, paneRects, plotWidth),
                    onScaleUpdate: (d) => _handleScaleUpdate(d, plotWidth),
                    onScaleEnd: _handleScaleEnd,
                    child: SizedBox(
                      width: size.width,
                      height: size.height,
                      child: Stack(
                        children: <Widget>[
                          CustomPaint(
                            size: size,
                            painter: _MultiPaneChartPainter(
                              controller: widget.controller,
                              paneRects: paneRects,
                              theme: theme,
                              crosshair: crosshair,
                              showGrid: widget.showGrid,
                            ),
                          ),
                          if (widget.legendBuilder != null)
                            Positioned(
                              left: 10,
                              top: 8,
                              child: IgnorePointer(
                                child: widget.legendBuilder!(
                                  context,
                                  crosshair,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MultiPaneChartPainter extends CustomPainter {
  const _MultiPaneChartPainter({
    required this.controller,
    required this.paneRects,
    required this.theme,
    required this.crosshair,
    required this.showGrid,
  });

  final ChartController controller;
  final List<Rect> paneRects;
  final InteractiveChartTheme theme;
  final CrosshairEvent? crosshair;
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    final timeScale = controller.timeScale;
    final range = timeScale.visibleLogicalRange();

    for (var p = 0; p < paneRects.length; p++) {
      final plotRect = paneRects[p];
      final priceScale = controller.priceScaleForPane(p);

      if (showGrid) {
        AxisRenderer.paintGrid(
          canvas: canvas,
          plotRect: plotRect,
          priceScale: priceScale,
          timeScale: timeScale,
          range: range,
          theme: theme,
        );
      }

      if (range != null) {
        canvas.save();
        canvas.translate(0, plotRect.top);
        final localPlotRect = Offset.zero & plotRect.size;
        for (final handle in controller.seriesForPane(p)) {
          SeriesRenderer.paintSeries(
            canvas: canvas,
            plotRect: localPlotRect,
            handle: handle,
            timeScale: timeScale,
            priceScale: priceScale,
            range: range,
          );
        }
        canvas.restore();
      }

      if (crosshair != null) {
        AxisRenderer.paintCrosshair(
          canvas: canvas,
          plotRect: plotRect,
          timeScale: timeScale,
          crosshair: CrosshairEvent(
            paneIndex: crosshair!.paneIndex,
            localPosition: Offset(
              crosshair!.localPosition.dx,
              plotRect.top + crosshair!.localPosition.dy,
            ),
            price: crosshair!.price,
            barIndex: crosshair!.barIndex,
            time: crosshair!.time,
            seriesData: crosshair!.seriesData,
          ),
          isActivePane: crosshair!.paneIndex == p,
          theme: theme,
        );
      }

      final axisRect = Rect.fromLTWH(
        plotRect.right,
        plotRect.top,
        theme.priceAxisWidth,
        plotRect.height,
      );
      AxisRenderer.paintPriceAxis(
        canvas: canvas,
        axisRect: axisRect,
        priceScale: priceScale,
        theme: theme,
        crosshairPrice: crosshair?.paneIndex == p ? crosshair?.price : null,
      );

      if (p > 0) {
        canvas.drawLine(
          Offset(0, plotRect.top),
          Offset(size.width, plotRect.top),
          Paint()
            ..color = theme.borderColor
            ..strokeWidth = 1.0,
        );
      }
    }

    final referenceData = _findReferenceData();
    final timeAxisRect = Rect.fromLTWH(
      0,
      size.height - theme.timeAxisHeight,
      paneRects.first.width,
      theme.timeAxisHeight,
    );
    AxisRenderer.paintTimeAxis(
      canvas: canvas,
      axisRect: timeAxisRect,
      timeScale: timeScale,
      referenceData: referenceData,
      range: range,
      theme: theme,
      crosshair: crosshair,
    );
  }

  List<WhitespaceData> _findReferenceData() {
    List<WhitespaceData> longest = const <WhitespaceData>[];
    for (final s in controller.series) {
      if (s.data.length > longest.length) {
        longest = s.data;
      }
    }
    return longest;
  }

  @override
  bool shouldRepaint(covariant _MultiPaneChartPainter oldDelegate) => true;
}
