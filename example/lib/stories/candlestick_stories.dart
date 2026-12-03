import 'package:flutter/widgets.dart';
import 'package:interactive_charts/interactive_charts.dart';
import 'package:widgetbook/widgetbook.dart';

import '../data/sample_data.dart';
import 'chart_story_shell.dart';

/// Builds Widgetbook components for OHLC financial series ([CandlestickSeries] & [BarSeries]).
List<WidgetbookComponent> buildOhlcComponents() {
  return <WidgetbookComponent>[
    WidgetbookComponent(
      name: 'CandlestickSeries',
      useCases: <WidgetbookUseCase>[
        WidgetbookUseCase(
          name: 'Default',
          builder: (context) {
            final barCount = context.knobs.int.slider(
              label: 'Bar count',
              initialValue: 120,
              min: 30,
              max: 300,
            );
            final showGrid = context.knobs.boolean(
              label: 'Show grid',
              initialValue: true,
            );
            final priceLineVisible = context.knobs.boolean(
              label: 'Price line visible',
              initialValue: true,
            );
            final lastValueVisible = context.knobs.boolean(
              label: 'Last value badge',
              initialValue: true,
            );

            final bars = SampleChartData.generateOhlcBars(count: barCount);
            return ChartStoryShell(
              title: 'ACME / USD — Candlestick',
              configKey: (barCount, priceLineVisible, lastValueVisible),
              showGrid: showGrid,
              onSetup: (controller) {
                final candles = controller.addSeries(
                  CandlestickSeries(
                    id: 'price',
                    title: 'ACME / USD',
                    priceLineVisible: priceLineVisible,
                    lastValueVisible: lastValueVisible,
                  ),
                );
                candles.setData(bars);
                if (priceLineVisible) {
                  candles.addPriceLine(
                    PriceLineOptions(
                      price: bars.last.close,
                      title: 'Last',
                      color: const Color(0xFF38BDF8),
                    ),
                  );
                }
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
      name: 'BarSeries',
      useCases: <WidgetbookUseCase>[
        WidgetbookUseCase(
          name: 'OHLC Bars',
          builder: (context) {
            final barCount = context.knobs.int.slider(
              label: 'Bar count',
              initialValue: 90,
              min: 30,
              max: 240,
            );
            final thinBars = context.knobs.boolean(
              label: 'Thin bars',
              initialValue: true,
            );
            final showGrid = context.knobs.boolean(
              label: 'Show grid',
              initialValue: true,
            );

            final bars = SampleChartData.generateOhlcBars(count: barCount);
            return ChartStoryShell(
              title: 'ACME / USD — OHLC Bars',
              configKey: (barCount, thinBars),
              showGrid: showGrid,
              onSetup: (controller) {
                controller
                    .addSeries(
                      BarSeries(
                        id: 'ohlc',
                        title: 'ACME / USD',
                        thinBars: thinBars,
                      ),
                    )
                    .setData(bars);
              },
            );
          },
        ),
      ],
    ),
  ];
}
