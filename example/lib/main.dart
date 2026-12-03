import 'package:flutter/widgets.dart';
import 'package:interactive_charts/interactive_charts.dart';
import 'package:widgetbook/widgetbook.dart';

import 'stories/candlestick_stories.dart';
import 'stories/line_area_stories.dart';
import 'stories/multi_pane_stories.dart';

void main() {
  runApp(const InteractiveChartsWidgetbookApp());
}

/// Widgetbook workbench for cataloging and developing [InteractiveChart]
/// series, themes, and multi-pane layouts.
class InteractiveChartsWidgetbookApp extends StatelessWidget {
  /// Creates an [InteractiveChartsWidgetbookApp].
  const InteractiveChartsWidgetbookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Widgetbook.material(
      directories: <WidgetbookNode>[
        WidgetbookCategory(
          name: 'Chart Series',
          children: <WidgetbookNode>[
            ...buildOhlcComponents(),
            ...buildSingleValueComponents(),
          ],
        ),
        WidgetbookCategory(
          name: 'Multi-Pane Layouts',
          children: buildMultiPaneComponents(),
        ),
      ],
      addons: <WidgetbookAddon>[
        ThemeAddon<InteractiveChartTheme>(
          themes: <WidgetbookTheme<InteractiveChartTheme>>[
            const WidgetbookTheme<InteractiveChartTheme>(
              name: 'Dark',
              data: InteractiveChartTheme.dark(),
            ),
            const WidgetbookTheme<InteractiveChartTheme>(
              name: 'Light',
              data: InteractiveChartTheme.light(),
            ),
          ],
          themeBuilder: (context, chartTheme, child) {
            return InteractiveChartThemeProvider(
              data: chartTheme,
              child: child,
            );
          },
        ),
        AlignmentAddon(),
      ],
    );
  }
}
