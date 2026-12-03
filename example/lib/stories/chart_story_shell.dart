import 'package:flutter/widgets.dart';
import 'package:interactive_charts/interactive_charts.dart';

/// Callback that configures series and data on a [ChartController].
typedef ChartControllerSetup = void Function(ChartController controller);

/// Reusable Widgetbook story container managing a [ChartController] lifecycle.
class ChartStoryShell extends StatefulWidget {
  /// Creates a [ChartStoryShell].
  const ChartStoryShell({
    required this.title,
    required this.configKey,
    required this.onSetup,
    super.key,
    this.showGrid = true,
    this.paneRatios,
    this.legendBuilder,
  });

  /// Header title displayed above the chart.
  final String title;

  /// Value key compared in [didUpdateWidget] to rebuild the controller when knobs change.
  final Object configKey;

  /// Callback invoked to register series and load data.
  final ChartControllerSetup onSetup;

  /// Whether to render background grid lines.
  final bool showGrid;

  /// Optional relative pane height weights.
  final List<double>? paneRatios;

  /// Optional top-left crosshair legend builder.
  final ChartLegendBuilder? legendBuilder;

  @override
  State<ChartStoryShell> createState() => _ChartStoryShellState();
}

class _ChartStoryShellState extends State<ChartStoryShell> {
  late ChartController _controller;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void didUpdateWidget(ChartStoryShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.configKey != widget.configKey) {
      _controller.dispose();
      _initController();
    }
  }

  void _initController() {
    _controller = ChartController();
    widget.onSetup(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = InteractiveChartTheme.of(context);
    final isDark = chartTheme.backgroundColor.computeLuminance() < 0.5;
    final foreground = isDark
        ? const Color(0xFFF8FAFC)
        : const Color(0xFF0F172A);
    final buttonBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

    return ColoredBox(
      color: chartTheme.backgroundColor,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: <Widget>[
                Text(
                  widget.title,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _controller.fitContent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: buttonBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Fit Content',
                      style: TextStyle(
                        color: foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: InteractiveChart(
              controller: _controller,
              theme: chartTheme,
              paneRatios: widget.paneRatios,
              showGrid: widget.showGrid,
              legendBuilder: widget.legendBuilder,
            ),
          ),
        ],
      ),
    );
  }
}
