import 'dart:math' as math;

/// Vertical scaling mode for a [PriceScale].
enum PriceScaleMode {
  /// Standard linear price mapping.
  normal,

  /// Base-10 logarithmic price mapping (positive values only).
  logarithmic,

  /// Percentage change relative to the first visible value.
  percentage,
}

/// Horizontal placement of a price axis.
enum PriceScalePosition {
  /// Rendered on the left edge of the pane.
  left,

  /// Rendered on the right edge of the pane.
  right,

  /// Hidden (overlay scale).
  none,
}

/// Minimum and maximum price bounds.
class PriceRange {
  /// Creates a [PriceRange].
  const PriceRange({required this.min, required this.max});

  /// Lower bound.
  final double min;

  /// Upper bound.
  final double max;

  /// Span between [max] and [min].
  double get span => max - min;

  /// Returns a range expanded by top and bottom fractional margins.
  PriceRange withMargins({
    double topMargin = 0.08,
    double bottomMargin = 0.08,
  }) {
    final s = span == 0 ? (min == 0 ? 1.0 : min.abs() * 0.1) : span;
    final topPad = s * topMargin;
    final bottomPad = s * bottomMargin;
    return PriceRange(min: min - bottomPad, max: max + topPad);
  }
}

/// Manages vertical price-to-coordinate mapping, auto-scaling, and nice ticks.
class PriceScale {
  /// Creates a [PriceScale].
  PriceScale({
    this.mode = PriceScaleMode.normal,
    this.position = PriceScalePosition.right,
    this.autoScale = true,
    this.topMargin = 0.08,
    this.bottomMargin = 0.08,
  });

  /// Scaling mode.
  PriceScaleMode mode;

  /// Axis position.
  PriceScalePosition position;

  /// Whether the range automatically fits visible data.
  bool autoScale;

  /// Fractional top padding inside the plot area.
  final double topMargin;

  /// Fractional bottom padding inside the plot area.
  final double bottomMargin;

  PriceRange _range = const PriceRange(min: 0, max: 100);
  double _height = 1.0;
  double _baseValue = 1.0;

  /// Active price range.
  PriceRange get range => _range;

  /// Updates viewport height and optional auto-scaled data range.
  void updateMetrics({
    double? height,
    PriceRange? dataRange,
    double? percentageBaseValue,
  }) {
    if (height != null && height > 0) {
      _height = height;
    }
    if (percentageBaseValue != null && percentageBaseValue != 0) {
      _baseValue = percentageBaseValue;
    }
    if (autoScale && dataRange != null) {
      _range = dataRange.withMargins(
        topMargin: topMargin,
        bottomMargin: bottomMargin,
      );
    }
  }

  /// Manually overrides the visible price range and disables [autoScale].
  void setManualRange(PriceRange range) {
    autoScale = false;
    _range = range;
  }

  /// Scales the current range vertically around its center (for axis dragging).
  void scaleByFactor(double factor) {
    if (factor <= 0) return;
    autoScale = false;
    final center = (_range.min + _range.max) * 0.5;
    final halfSpan = (_range.span * 0.5) * factor;
    if (halfSpan <= 1e-9) return;
    _range = PriceRange(min: center - halfSpan, max: center + halfSpan);
  }

  /// Converts a raw [price] to a y-coordinate in pixels within `[0, height]`.
  double priceToCoordinate(double price) {
    final tMin = _transform(_range.min);
    final tMax = _transform(_range.max);
    final tVal = _transform(price);
    final denom = tMax - tMin;
    if (denom == 0) return _height * 0.5;
    final norm = (tVal - tMin) / denom;
    return _height - norm * _height;
  }

  /// Converts a pixel [y]-coordinate to a raw price value.
  double coordinateToPrice(double y) {
    final tMin = _transform(_range.min);
    final tMax = _transform(_range.max);
    final norm = (_height - y) / (_height == 0 ? 1.0 : _height);
    final tVal = tMin + norm * (tMax - tMin);
    return _inverseTransform(tVal);
  }

  /// Formats a [price] for axis labels according to [mode].
  String formatPrice(double price) {
    if (mode == PriceScaleMode.percentage) {
      final pct = ((price - _baseValue) / _baseValue) * 100.0;
      return '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(2)}%';
    }
    final abs = price.abs();
    if (abs >= 1000) return price.toStringAsFixed(0);
    if (abs >= 10) return price.toStringAsFixed(2);
    return price.toStringAsFixed(4);
  }

  /// Generates nicely spaced tick values inside the current range.
  List<double> generateTicks({int targetCount = 6}) {
    final span = _range.span;
    if (span <= 0 || !span.isFinite) return const <double>[];

    final rawStep = span / math.max(1, targetCount);
    final magnitude = math.pow(10, (math.log(rawStep) / math.ln10).floor());
    final residual = rawStep / magnitude;

    final double niceFraction;
    if (residual <= 1.5) {
      niceFraction = 1.0;
    } else if (residual <= 3.0) {
      niceFraction = 2.0;
    } else if (residual <= 7.0) {
      niceFraction = 5.0;
    } else {
      niceFraction = 10.0;
    }

    final step = niceFraction * magnitude;
    final start = (_range.min / step).ceil() * step;
    final ticks = <double>[];
    for (var v = start; v <= _range.max + step * 1e-6; v += step) {
      ticks.add(v);
      if (ticks.length > 32) break;
    }
    return ticks;
  }

  double _transform(double price) {
    return switch (mode) {
      PriceScaleMode.normal => price,
      PriceScaleMode.logarithmic =>
        price <= 0 ? -10.0 : math.log(price) / math.ln10,
      PriceScaleMode.percentage => ((price - _baseValue) / _baseValue) * 100.0,
    };
  }

  double _inverseTransform(double value) {
    return switch (mode) {
      PriceScaleMode.normal => value,
      PriceScaleMode.logarithmic => math.pow(10, value).toDouble(),
      PriceScaleMode.percentage => _baseValue * (1.0 + value / 100.0),
    };
  }
}
