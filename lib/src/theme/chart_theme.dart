import 'package:flutter/widgets.dart';

/// Visual styling for [InteractiveChart] and its panes, axes, and crosshair.
class InteractiveChartTheme {
  /// Creates an [InteractiveChartTheme].
  const InteractiveChartTheme({
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.gridColor = const Color(0x140F172A),
    this.borderColor = const Color(0x240F172A),
    this.crosshairColor = const Color(0x73334155),
    this.crosshairLabelBackgroundColor = const Color(0xFF1E293B),
    this.crosshairLabelStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 11,
      fontWeight: FontWeight.w600,
    ),
    this.axisLabelStyle = const TextStyle(
      color: Color(0x990F172A),
      fontSize: 11,
    ),
    this.priceAxisWidth = 64.0,
    this.timeAxisHeight = 26.0,
  });

  /// Light theme preset.
  const InteractiveChartTheme.light() : this();

  /// Dark theme preset modeled after trading terminals.
  const InteractiveChartTheme.dark()
      : backgroundColor = const Color(0xFF0F172A),
        gridColor = const Color(0x1FFFFFFF),
        borderColor = const Color(0x2EFFFFFF),
        crosshairColor = const Color(0x8894A3B8),
        crosshairLabelBackgroundColor = const Color(0xFF334155),
        crosshairLabelStyle = const TextStyle(
          color: Color(0xFFF8FAFC),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        axisLabelStyle = const TextStyle(
          color: Color(0x99E2E8F0),
          fontSize: 11,
        ),
        priceAxisWidth = 64.0,
        timeAxisHeight = 26.0;

  /// Chart canvas background color.
  final Color backgroundColor;

  /// Horizontal and vertical grid line color.
  final Color gridColor;

  /// Pane separator and axis border color.
  final Color borderColor;

  /// Crosshair line color.
  final Color crosshairColor;

  /// Background color of price/time crosshair badges.
  final Color crosshairLabelBackgroundColor;

  /// Text style of price/time crosshair badges.
  final TextStyle crosshairLabelStyle;

  /// Text style of price and time axis tick labels.
  final TextStyle axisLabelStyle;

  /// Width reserved for the right price axis in logical pixels.
  final double priceAxisWidth;

  /// Height reserved for the bottom time axis in logical pixels.
  final double timeAxisHeight;

  /// Resolves the nearest [InteractiveChartTheme] from [context], falling back
  /// to [InteractiveChartTheme.light].
  static InteractiveChartTheme of(BuildContext context) {
    final provider = context
        .dependOnInheritedWidgetOfExactType<InteractiveChartThemeProvider>();
    return provider?.data ?? const InteractiveChartTheme.light();
  }

  /// Returns a copy of this theme with the specified fields replaced.
  InteractiveChartTheme copyWith({
    Color? backgroundColor,
    Color? gridColor,
    Color? borderColor,
    Color? crosshairColor,
    Color? crosshairLabelBackgroundColor,
    TextStyle? crosshairLabelStyle,
    TextStyle? axisLabelStyle,
    double? priceAxisWidth,
    double? timeAxisHeight,
  }) {
    return InteractiveChartTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      gridColor: gridColor ?? this.gridColor,
      borderColor: borderColor ?? this.borderColor,
      crosshairColor: crosshairColor ?? this.crosshairColor,
      crosshairLabelBackgroundColor:
          crosshairLabelBackgroundColor ?? this.crosshairLabelBackgroundColor,
      crosshairLabelStyle: crosshairLabelStyle ?? this.crosshairLabelStyle,
      axisLabelStyle: axisLabelStyle ?? this.axisLabelStyle,
      priceAxisWidth: priceAxisWidth ?? this.priceAxisWidth,
      timeAxisHeight: timeAxisHeight ?? this.timeAxisHeight,
    );
  }
}

/// Supplies an [InteractiveChartTheme] to descendant chart widgets.
class InteractiveChartThemeProvider extends InheritedTheme {
  /// Creates an [InteractiveChartThemeProvider] with [data].
  const InteractiveChartThemeProvider({
    required this.data,
    required super.child,
    super.key,
  });

  /// The theme data provided to descendants.
  final InteractiveChartTheme data;

  @override
  bool updateShouldNotify(InteractiveChartThemeProvider oldWidget) =>
      data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) {
    return InteractiveChartThemeProvider(data: data, child: child);
  }
}
