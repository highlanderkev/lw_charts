import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../models/time_series_data.dart';
import '../scales/price_scale.dart';
import '../scales/time_scale.dart';
import '../series/chart_series.dart';

/// Snapshot of the active crosshair position and bar values across series.
class CrosshairEvent {
  /// Creates a [CrosshairEvent].
  const CrosshairEvent({
    required this.paneIndex,
    required this.localPosition,
    required this.price,
    this.barIndex,
    this.time,
    this.seriesData = const <String, WhitespaceData>{},
  });

  /// Pane index currently under the pointer.
  final int paneIndex;

  /// Pointer offset in pane plot coordinates.
  final Offset localPosition;

  /// Price value corresponding to `localPosition.dy` in [paneIndex].
  final double price;

  /// Nearest bar index, or `null` if no bars exist.
  final int? barIndex;

  /// Time key of the nearest bar, or `null`.
  final ChartTime? time;

  /// Map of `seriesId -> data item` at [barIndex].
  final Map<String, WhitespaceData> seriesData;
}

/// Imperative handle for mutating a single series' data, markers, and price lines.
class SeriesHandle<T extends WhitespaceData> {
  SeriesHandle._(this._controller, this._definition);

  final ChartController _controller;
  SeriesDefinition<T> _definition;
  final List<T> _data = <T>[];
  final List<SeriesMarker> _markers = <SeriesMarker>[];
  final List<PriceLineOptions> _priceLines = <PriceLineOptions>[];

  /// Current series definition.
  SeriesDefinition<T> get definition => _definition;

  /// Unmodifiable view of the series data ordered by time.
  UnmodifiableListView<T> get data => UnmodifiableListView<T>(_data);

  /// Unmodifiable view of attached markers.
  UnmodifiableListView<SeriesMarker> get markers =>
      UnmodifiableListView<SeriesMarker>(_markers);

  /// Unmodifiable view of attached price lines.
  UnmodifiableListView<PriceLineOptions> get priceLines =>
      UnmodifiableListView<PriceLineOptions>(_priceLines);

  /// Replaces all data in this series, sorting chronologically by [ChartTime].
  void setData(List<T> items) {
    _data
      ..clear()
      ..addAll(items);
    _data.sort((a, b) => a.time.compareTo(b.time));
    _controller._onSeriesMutated();
  }

  /// Appends a new bar or updates the latest bar in `O(1)` when [bar.time]
  /// matches or succeeds the last bar.
  void update(T bar) {
    if (_data.isEmpty) {
      _data.add(bar);
      _controller._onSeriesMutated();
      return;
    }

    final cmp = bar.time.compareTo(_data.last.time);
    if (cmp == 0) {
      _data[_data.length - 1] = bar;
    } else if (cmp > 0) {
      _data.add(bar);
    } else {
      final idx = _lowerBound(bar.time);
      if (idx < _data.length && _data[idx].time.compareTo(bar.time) == 0) {
        _data[idx] = bar;
      } else {
        _data.insert(idx, bar);
      }
    }
    _controller._onSeriesMutated();
  }

  /// Replaces all markers attached to this series.
  void setMarkers(List<SeriesMarker> markers) {
    _markers
      ..clear()
      ..addAll(markers);
    _controller._notify();
  }

  /// Adds a horizontal [PriceLineOptions] to this series.
  void addPriceLine(PriceLineOptions options) {
    _priceLines.add(options);
    _controller._notify();
  }

  /// Removes a previously added [PriceLineOptions].
  void removePriceLine(PriceLineOptions options) {
    _priceLines.remove(options);
    _controller._notify();
  }

  /// Updates the series definition (e.g. toggling visibility or colors).
  void applyOptions(SeriesDefinition<T> definition) {
    assert(definition.id == _definition.id);
    _definition = definition;
    _controller._notify();
  }

  /// Computes the min/max [PriceRange] strictly within [range].
  PriceRange? computeVisiblePriceRange(LogicalRange range) {
    if (!_definition.visible || _data.isEmpty) return null;
    final from = range.from.clamp(0, _data.length - 1);
    final to = range.to.clamp(0, _data.length - 1);
    if (to < from) return null;

    var minPrice = double.infinity;
    var maxPrice = double.negativeInfinity;

    for (var i = from; i <= to; i++) {
      final item = _data[i];
      if (item is OhlcData) {
        if (item.low < minPrice) minPrice = item.low;
        if (item.high > maxPrice) maxPrice = item.high;
      } else if (item is SingleValueData) {
        if (item.value < minPrice) minPrice = item.value;
        if (item.value > maxPrice) maxPrice = item.value;
      }
    }

    if (!minPrice.isFinite || !maxPrice.isFinite) return null;
    if (_definition case HistogramSeries(:final base)) {
      minPrice = math.min(minPrice, base);
      maxPrice = math.max(maxPrice, base);
    }
    return PriceRange(min: minPrice, max: maxPrice);
  }

  /// Returns the latest numeric value (close or value), if any.
  double? get latestValue {
    for (var i = _data.length - 1; i >= 0; i--) {
      final item = _data[i];
      if (item is OhlcData) return item.close;
      if (item is SingleValueData) return item.value;
    }
    return null;
  }

  int _lowerBound(ChartTime target) {
    var lo = 0;
    var hi = _data.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_data[mid].time.compareTo(target) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }
}

/// Imperative controller managing series, scales, viewport, and crosshair state.
class ChartController extends ChangeNotifier {
  /// Creates a [ChartController] with an optional initial [TimeScale].
  ChartController({TimeScale? timeScale})
      : timeScale = timeScale ?? TimeScale();

  /// Shared horizontal time scale across all panes.
  final TimeScale timeScale;

  final Map<String, SeriesHandle<WhitespaceData>> _series =
      <String, SeriesHandle<WhitespaceData>>{};
  final Map<int, PriceScale> _priceScales = <int, PriceScale>{};

  /// Reactive crosshair state.
  final ValueNotifier<CrosshairEvent?> crosshair =
      ValueNotifier<CrosshairEvent?>(null);

  /// Reactive visible logical range.
  final ValueNotifier<LogicalRange?> visibleRange =
      ValueNotifier<LogicalRange?>(null);

  /// All registered series handles in insertion order.
  Iterable<SeriesHandle<WhitespaceData>> get series => _series.values;

  /// Returns all series belonging to [paneIndex].
  List<SeriesHandle<WhitespaceData>> seriesForPane(int paneIndex) {
    return _series.values
        .where((s) => s.definition.paneIndex == paneIndex)
        .toList(growable: false);
  }

  /// Returns the highest pane index currently in use, or `0`.
  int get paneCount {
    if (_series.isEmpty) return 1;
    var maxPane = 0;
    for (final s in _series.values) {
      if (s.definition.paneIndex > maxPane) {
        maxPane = s.definition.paneIndex;
      }
    }
    return maxPane + 1;
  }

  /// Returns or creates the [PriceScale] for [paneIndex].
  PriceScale priceScaleForPane(int paneIndex) {
    return _priceScales.putIfAbsent(paneIndex, PriceScale.new);
  }

  /// Registers a new typed series and returns its [SeriesHandle].
  SeriesHandle<T> addSeries<T extends WhitespaceData>(
    SeriesDefinition<T> definition,
  ) {
    if (_series.containsKey(definition.id)) {
      throw ArgumentError('Series "${definition.id}" already exists.');
    }
    final handle = SeriesHandle<T>._(this, definition);
    _series[definition.id] = handle;
    priceScaleForPane(definition.paneIndex);
    _onSeriesMutated();
    return handle;
  }

  /// Removes the series with [seriesId].
  void removeSeries(String seriesId) {
    if (_series.remove(seriesId) != null) {
      _onSeriesMutated();
    }
  }

  /// Fits all bars into the current viewport width.
  void fitContent() {
    timeScale.fitContent();
    _syncVisibleRange();
    notifyListeners();
  }

  /// Scrolls to the latest bar.
  void scrollToRealTime() {
    timeScale.scrollToRealTime();
    _syncVisibleRange();
    notifyListeners();
  }

  /// Scrolls horizontally by [dx] pixels.
  void scrollByPixels(double dx) {
    timeScale.scrollByPixels(dx);
    _syncVisibleRange();
    notifyListeners();
  }

  /// Zooms horizontally around [anchorX].
  void zoomAtCoordinate(double scaleFactor, double anchorX) {
    timeScale.zoomAtCoordinate(scaleFactor, anchorX);
    _syncVisibleRange();
    notifyListeners();
  }

  /// Sets the visible logical range explicitly.
  void setVisibleLogicalRange(LogicalRange range) {
    timeScale.setVisibleLogicalRange(range);
    _syncVisibleRange();
    notifyListeners();
  }

  /// Updates the crosshair position for [paneIndex] at [localPosition].
  void updateCrosshair({
    required int paneIndex,
    required Offset localPosition,
  }) {
    final priceScale = priceScaleForPane(paneIndex);
    final price = priceScale.coordinateToPrice(localPosition.dy);
    final barIndex = timeScale.coordinateToNearestIndex(localPosition.dx);

    ChartTime? time;
    final values = <String, WhitespaceData>{};
    if (barIndex != null) {
      for (final s in _series.values) {
        if (barIndex >= 0 && barIndex < s.data.length) {
          final item = s.data[barIndex];
          values[s.definition.id] = item;
          time ??= item.time;
        }
      }
    }

    crosshair.value = CrosshairEvent(
      paneIndex: paneIndex,
      localPosition: localPosition,
      price: price,
      barIndex: barIndex,
      time: time,
      seriesData: values,
    );
  }

  /// Clears the active crosshair.
  void clearCrosshair() {
    if (crosshair.value != null) {
      crosshair.value = null;
    }
  }

  /// Recomputes auto-scaled price ranges for all panes based on current
  /// visible logical range.
  void syncPaneScales() {
    final range = timeScale.visibleLogicalRange();
    visibleRange.value = range;
    if (range == null) return;

    for (var p = 0; p < paneCount; p++) {
      final scale = priceScaleForPane(p);
      if (!scale.autoScale) continue;

      var minP = double.infinity;
      var maxP = double.negativeInfinity;
      double? firstVal;

      for (final s in seriesForPane(p)) {
        final r = s.computeVisiblePriceRange(range);
        if (r != null) {
          if (r.min < minP) minP = r.min;
          if (r.max > maxP) maxP = r.max;
        }
        if (firstVal == null &&
            range.from >= 0 &&
            range.from < s.data.length) {
          final first = s.data[range.from];
          if (first is OhlcData) {
            firstVal = first.close;
          } else if (first is SingleValueData) {
            firstVal = first.value;
          }
        }
      }

      if (minP.isFinite && maxP.isFinite) {
        scale.updateMetrics(
          dataRange: PriceRange(min: minP, max: maxP),
          percentageBaseValue: firstVal,
        );
      }
    }
  }

  void _onSeriesMutated() {
    var maxLen = 0;
    for (final s in _series.values) {
      if (s.data.length > maxLen) maxLen = s.data.length;
    }
    timeScale.updateMetrics(barCount: maxLen);
    _syncVisibleRange();
    notifyListeners();
  }

  void _syncVisibleRange() {
    visibleRange.value = timeScale.visibleLogicalRange();
  }

  void _notify() {
    notifyListeners();
  }

  @override
  void dispose() {
    crosshair.dispose();
    visibleRange.dispose();
    super.dispose();
  }
}
