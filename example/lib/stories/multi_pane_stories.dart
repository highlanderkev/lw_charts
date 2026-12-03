import 'package:flutter/widgets.dart';
import 'package:interactive_charts/interactive_charts.dart';
import 'package:widgetbook/widgetbook.dart';

import '../data/sample_data.dart';
import 'chart_story_shell.dart';

/// Builds Widgetbook components for multi-pane technical analysis layouts.
List<WidgetbookComponent> buildMultiPaneComponents() {
  return <WidgetbookComponent>[
    WidgetbookComponent(
      name: 'Price + SMA + Volume',
      useCases: <WidgetbookUseCase>[
        WidgetbookUseCase(
          name: 'Two Panes',
          builder: (context) {
            final smaPeriod = context.knobs.int.slider(
              label: 'SMA period',
              initialValue: 10,
              min: 3,
              max: 30,
            );
            final primaryRatio = context.knobs.double.slider(
              label: 'Primary pane ratio',
              initialValue: 0.72,
              min: 0.5,
              max: 0.85,
            );
            final showGrid = context.knobs.boolean(
              label: 'Show grid',
              initialValue: true,
            );

            final bars = SampleChartData.generateOhlcBars(count: 120);
            final sma = SampleChartData.computeSma(bars, period: smaPeriod);
            final volume = SampleChartData.generateVolume(bars);

            return ChartStoryShell(
              title: 'ACME / USD — Price & Volume',
              configKey: smaPeriod,
              showGrid: showGrid,
              paneRatios: <double>[primaryRatio, 1.0 - primaryRatio],
              onSetup: (controller) {
                final candles = controller.addSeries(
                  const CandlestickSeries(id: 'price', title: 'ACME / USD'),
                );
                final ma = controller.addSeries(
                  LineSeries(
                    id: 'sma',
                    title: 'SMA($smaPeriod)',
                    color: const Color(0xFFF59E0B),
                    lineWidth: 1.5,
                    priceLineVisible: false,
                  ),
                );
                final vol = controller.addSeries(
                  const HistogramSeries(
                    id: 'volume',
                    paneIndex: 1,
                    title: 'Volume',
                  ),
                );

                candles.setData(bars);
                ma.setData(sma);
                vol.setData(volume);
                candles.addPriceLine(
                  PriceLineOptions(
                    price: bars.last.close,
                    title: 'Last',
                    color: const Color(0xFF38BDF8),
                  ),
                );
              },
              legendBuilder: (context, crosshair) {
                final bar = crosshair?.seriesData['price'];
                if (bar is! OhlcData) return const SizedBox.shrink();
                final theme = InteractiveChartTheme.of(context);
                return Text(
                  'O ${bar.open.toStringAsFixed(2)}  '
                  'H ${bar.high.toStringAsFixed(2)}  '
                  'L ${bar.low.toStringAsFixed(2)}  '
                  'C ${bar.close.toStringAsFixed(2)}',
                  style: theme.axisLabelStyle,
                );
              },
            );
          },
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'Three-Pane Technical',
      useCases: <WidgetbookUseCase>[
        WidgetbookUseCase(
          name: 'Price + Volume + Momentum',
          builder: (context) {
            final showGrid = context.knobs.boolean(
              label: 'Show grid',
              initialValue: true,
            );
            final bars = SampleChartData.generateOhlcBars(count: 140);
            final volume = SampleChartData.generateVolume(bars);
            final momentum = SampleChartData.generateOscillator(bars);

            return ChartStoryShell(
              title: 'ACME / USD — 3-Pane Technical',
              configKey: '3-pane',
              showGrid: showGrid,
              paneRatios: const <double>[0.58, 0.21, 0.21],
              onSetup: (controller) {
                controller
                    .addSeries(
                      const CandlestickSeries(id: 'price', title: 'ACME / USD'),
                    )
                    .setData(bars);
                controller
                    .addSeries(
                      const HistogramSeries(
                        id: 'volume',
                        paneIndex: 1,
                        title: 'Volume',
                      ),
                    )
                    .setData(volume);
                controller
                    .addSeries(
                      const BaselineSeries(
                        id: 'momentum',
                        paneIndex: 2,
                        baseValue: 0.0,
                        title: 'Momentum',
                      ),
                    )
                    .setData(momentum);
              },
            );
          },
        ),
      ],
    ),
  ];
}
