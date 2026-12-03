import 'package:flutter/widgets.dart';
import 'package:interactive_charts/interactive_charts.dart';
import 'package:widgetbook/widgetbook.dart';

import '../data/sample_data.dart';
import 'chart_story_shell.dart';

/// Builds Widgetbook components for [LineSeries], [AreaSeries], and [BaselineSeries].
List<WidgetbookComponent> buildSingleValueComponents() {
  return <WidgetbookComponent>[
    WidgetbookComponent(
      name: 'LineSeries',
      useCases: <WidgetbookUseCase>[
        WidgetbookUseCase(
          name: 'Default',
          builder: (context) {
            final lineWidth = context.knobs.double.slider(
              label: 'Line width',
              initialValue: 2.0,
              min: 1.0,
              max: 5.0,
            );
            final lineStyle = context.knobs.object.dropdown<ChartLineStyle>(
              label: 'Line style',
              options: ChartLineStyle.values,
              labelBuilder: (style) => style.name,
            );
            final showGrid = context.knobs.boolean(
              label: 'Show grid',
              initialValue: true,
            );

            final bars = SampleChartData.generateOhlcBars(count: 100);
            final closes = SampleChartData.closePrices(bars);

            return ChartStoryShell(
              title: 'Line Series',
              configKey: (lineWidth, lineStyle),
              showGrid: showGrid,
              onSetup: (controller) {
                controller
                    .addSeries(
                      LineSeries(
                        id: 'line',
                        title: 'Close',
                        lineWidth: lineWidth,
                        lineStyle: lineStyle,
                      ),
                    )
                    .setData(closes);
              },
            );
          },
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'AreaSeries',
      useCases: <WidgetbookUseCase>[
        WidgetbookUseCase(
          name: 'Gradient Fill',
          builder: (context) {
            final lineWidth = context.knobs.double.slider(
              label: 'Line width',
              initialValue: 2.0,
              min: 1.0,
              max: 5.0,
            );
            final showGrid = context.knobs.boolean(
              label: 'Show grid',
              initialValue: true,
            );

            final bars = SampleChartData.generateOhlcBars(count: 100);
            final closes = SampleChartData.closePrices(bars);

            return ChartStoryShell(
              title: 'Area Series',
              configKey: lineWidth,
              showGrid: showGrid,
              onSetup: (controller) {
                controller
                    .addSeries(
                      AreaSeries(
                        id: 'area',
                        title: 'Close',
                        lineWidth: lineWidth,
                      ),
                    )
                    .setData(closes);
              },
            );
          },
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'BaselineSeries',
      useCases: <WidgetbookUseCase>[
        WidgetbookUseCase(
          name: 'Threshold Split',
          builder: (context) {
            final baseValue = context.knobs.double.slider(
              label: 'Base value',
              initialValue: 145.0,
              min: 120.0,
              max: 170.0,
            );
            final showGrid = context.knobs.boolean(
              label: 'Show grid',
              initialValue: true,
            );

            final bars = SampleChartData.generateOhlcBars(count: 100);
            final closes = SampleChartData.closePrices(bars);

            return ChartStoryShell(
              title: 'Baseline Series',
              configKey: baseValue,
              showGrid: showGrid,
              onSetup: (controller) {
                controller
                    .addSeries(
                      BaselineSeries(
                        id: 'baseline',
                        title: 'Baseline',
                        baseValue: baseValue,
                      ),
                    )
                    .setData(closes);
              },
            );
          },
        ),
      ],
    ),
  ];
}
