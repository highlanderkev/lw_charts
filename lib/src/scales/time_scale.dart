import 'dart:math' as math;

/// Inclusive integer range of bar indices visible in the viewport.
class LogicalRange {
  /// Creates a [LogicalRange] from [from] to [to].
  const LogicalRange({
    required this.from,
    required this.to,
  });

  /// First visible bar index.
  final int from;

  /// Last visible bar index.
  final int to;

  /// Number of bars covered by this range.
  int get length => math.max(0, to - from + 1);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LogicalRange && from == other.from && to == other.to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'LogicalRange(from: $from, to: $to)';
}

/// Manages horizontal index-to-pixel mapping, panning, and zooming.
class TimeScale {
  /// Creates a [TimeScale].
  TimeScale({
    this._barSpacing = 8.0,
    this._rightOffset = 2.0,
    this.minBarSpacing = 1.5,
    this.maxBarSpacing = 48.0,
  });

  /// Minimum allowed pixels per bar.
  final double minBarSpacing;

  /// Maximum allowed pixels per bar.
  final double maxBarSpacing;

  double _barSpacing;
  double _rightOffset;
  int _barCount = 0;
  double _width = 1.0;

  /// Current pixels allocated per bar.
  double get barSpacing => _barSpacing;

  /// Current whitespace bars to the right of the latest bar.
  double get rightOffset => _rightOffset;

  /// Total number of bars currently tracked by the time scale.
  int get barCount => _barCount;

  /// Current viewport width in logical pixels.
  double get width => _width;

  /// Updates the viewport [width] and total [barCount].
  void updateMetrics({double? width, int? barCount}) {
    if (width != null && width > 0) {
      _width = width;
    }
    if (barCount != null && barCount >= 0) {
      _barCount = barCount;
    }
  }

  /// Converts a bar [index] (can be fractional) to an x-coordinate in pixels.
  double indexToCoordinate(double index) {
    if (_barCount == 0) return _width;
    final lastIndex = _barCount - 1;
    final barsFromRight = (lastIndex - index) + _rightOffset;
    return _width - (barsFromRight + 0.5) * _barSpacing;
  }

  /// Converts a pixel [x]-coordinate to a fractional bar index.
  double coordinateToIndex(double x) {
    if (_barCount == 0) return 0;
    final lastIndex = _barCount - 1;
    final barsFromRight = (_width - x) / _barSpacing - 0.5;
    return lastIndex - (barsFromRight - _rightOffset);
  }

  /// Converts a pixel [x]-coordinate to the nearest valid bar index, or `null`
  /// if [barCount] is zero.
  int? coordinateToNearestIndex(double x) {
    if (_barCount == 0) return null;
    return coordinateToIndex(x).round().clamp(0, _barCount - 1);
  }

  /// Returns the clamped visible bar index range `[from, to]`, or `null` if
  /// there are no bars.
  LogicalRange? visibleLogicalRange({int overscan = 1}) {
    if (_barCount == 0) return null;
    final left = coordinateToIndex(0).floor() - overscan;
    final right = coordinateToIndex(_width).ceil() + overscan;
    final from = left.clamp(0, _barCount - 1);
    final to = right.clamp(0, _barCount - 1);
    if (to < from) return null;
    return LogicalRange(from: from, to: to);
  }

  /// Scrolls horizontally by [dx] pixels (positive drags content right,
  /// revealing older bars).
  void scrollByPixels(double dx) {
    if (_barCount == 0) return;
    _rightOffset += dx / _barSpacing;
    _clampRightOffset();
  }

  /// Zooms by [scaleFactor] (>1 zooms in, <1 zooms out) while keeping the bar
  /// under [anchorX] fixed at the same screen coordinate.
  void zoomAtCoordinate(double scaleFactor, double anchorX) {
    if (_barCount == 0 || scaleFactor <= 0) return;
    final anchorIndex = coordinateToIndex(anchorX);
    final nextSpacing = (_barSpacing * scaleFactor).clamp(
      minBarSpacing,
      maxBarSpacing,
    );
    if (nextSpacing == _barSpacing) return;

    _barSpacing = nextSpacing;
    final lastIndex = _barCount - 1;
    final barsFromRight = (_width - anchorX) / _barSpacing - 0.5;
    _rightOffset = barsFromRight - (lastIndex - anchorIndex);
    _clampRightOffset();
  }

  /// Fits all bars into the current viewport width.
  void fitContent({double paddingBars = 1.0}) {
    if (_barCount <= 0) return;
    final targetBars = _barCount + paddingBars;
    _barSpacing = (_width / targetBars).clamp(minBarSpacing, maxBarSpacing);
    _rightOffset = paddingBars * 0.5;
  }

  /// Scrolls to the latest bar with [offset] whitespace bars on the right.
  void scrollToRealTime({double offset = 2.0}) {
    _rightOffset = offset;
  }

  /// Explicitly sets the visible logical range.
  void setVisibleLogicalRange(LogicalRange range) {
    if (_barCount == 0) return;
    final span = math.max(1, range.to - range.from + 1);
    _barSpacing = (_width / span).clamp(minBarSpacing, maxBarSpacing);
    final lastIndex = _barCount - 1;
    _rightOffset = (lastIndex - range.to).toDouble() + 0.5;
    _clampRightOffset();
  }

  void _clampRightOffset() {
    final maxRight = _width / _barSpacing - 1.0;
    final minRight = -(_barCount - 1).toDouble() + 1.0;
    if (minRight <= maxRight) {
      _rightOffset = _rightOffset.clamp(minRight, maxRight);
    }
  }
}
