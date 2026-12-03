import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:interactive_charts/interactive_charts.dart';

void main() {
  runApp(const ExampleApp());
}

/// Sample financial charting application demonstrating [InteractiveChart].
class ExampleApp extends StatelessWidget {
  /// Creates an [ExampleApp].
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'Interactive Charts Demo',
      color: const Color(0xFF2563EB),
      builder: (context, child) => const FinancialChartDemoPage(),
    );
  }
}

/// Multi-pane financial chart demo with candlesticks, MA line, and volume.
class FinancialChartDemoPage extends StatefulWidget {
  /// Creates a [FinancialChartDemoPage].
  const FinancialChartDemoPage({super.key});

  @override
  State<FinancialChartDemoPage> createState() => _FinancialChartDemoPageState();
}

class _FinancialChartDemoPageState extends State<FinancialChartDemoPage> {
  late final ChartController _controller;
  bool _darkMode = true;

  @override
  void initState() {
    super.initState();
    _controller = ChartController();

    final candles = _controller.addSeries(
      const CandlestickSeries(id: 'price', title: 'ACME / USD'),
    );
    final ma = _controller.addSeries(
      const LineSeries(
        id: 'sma',
        title: 'SMA(10)',
        color: Color(0xFFF59E0B),
        lineWidth: 1.5,
        priceLineVisible: false,
      ),
    );
    final volume = _controller.addSeries(
      const HistogramSeries(id: 'volume', paneIndex: 1, title: 'Volume'),
    );

    final bars = _generateSampleBars(120);
    candles.setData(bars);

    final smaPoints = <WhitespaceData>[];
    for (var i = 0; i < bars.length; i++) {
      if (i < 9) {
        smaPoints.add(WhitespaceData(time: bars[i].time));
      } else {
        var sum = 0.0;
        for (var j = i - 9; j <= i; j++) {
          sum += bars[j].close;
        }
        smaPoints.add(SingleValueData(time: bars[i].time, value: sum / 10));
      }
    }
    ma.setData(smaPoints.whereType<SingleValueData>().toList(growable: false));

    final rng = math.Random(42);
    volume.setData(
      bars
          .map(
            (b) => HistogramData(
              time: b.time,
              value: 1000 + rng.nextDouble() * 4000,
              color: b.isUp
                  ? const Color(0x8816A34A)
                  : const Color(0x88DC2626),
            ),
          )
          .toList(growable: false),
    );

    candles.addPriceLine(
      PriceLineOptions(
        price: bars.last.close,
        title: 'Last',
        color: const Color(0xFF38BDF8),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<OhlcData> _generateSampleBars(int count) {
    final rng = math.Random(7);
    final start = DateTime.utc(2026, 1, 1);
    var price = 142.0;
    final result = <OhlcData>[];

    for (var i = 0; i < count; i++) {
      final delta = (rng.nextDouble() - 0.48) * 4.2;
      final open = price;
      final close = math.max(10.0, open + delta);
      final high = math.max(open, close) + rng.nextDouble() * 2.2;
      final low = math.max(1.0, math.min(open, close) - rng.nextDouble() * 2.2);
      result.add(
        OhlcData(
          time: ChartTime.dateTime(start.add(Duration(days: i))),
          open: open,
          high: high,
          low: low,
          close: close,
        ),
      );
      price = close;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = _darkMode
        ? const InteractiveChartTheme.dark()
        : const InteractiveChartTheme.light();

    return ColoredBox(
      color: theme.backgroundColor,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: <Widget>[
                  Text(
                    'ACME / USD',
                    style: TextStyle(
                      color: _darkMode
                          ? const Color(0xFFF8FAFC)
                          : const Color(0xFF0F172A),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  _ToolbarButton(
                    label: 'Fit',
                    darkMode: _darkMode,
                    onTap: _controller.fitContent,
                  ),
                  const SizedBox(width: 8),
                  _ToolbarButton(
                    label: _darkMode ? 'Light' : 'Dark',
                    darkMode: _darkMode,
                    onTap: () => setState(() => _darkMode = !_darkMode),
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveChart(
                controller: _controller,
                theme: theme,
                legendBuilder: (context, crosshair) {
                  final bar = crosshair?.seriesData['price'];
                  if (bar is! OhlcData) return const SizedBox.shrink();
                  return Text(
                    'O ${bar.open.toStringAsFixed(2)}  '
                    'H ${bar.high.toStringAsFixed(2)}  '
                    'L ${bar.low.toStringAsFixed(2)}  '
                    'C ${bar.close.toStringAsFixed(2)}',
                    style: theme.axisLabelStyle,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.label,
    required this.darkMode,
    required this.onTap,
  });

  final String label;
  final bool darkMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: darkMode ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: darkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
