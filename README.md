# lw_charts

[![Live Widgetbook Demo](https://img.shields.io/badge/demo-Widgetbook_Live-2563EB?style=for-the-badge)](https://highlanderkev.github.io/lw_charts/)

A high-performance, zero-Material-dependency Flutter financial and time-series charting library inspired by [TradingView Lightweight Charts](https://github.com/tradingview/lightweight-charts).

> Explore all series types (`CandlestickSeries`, `BarSeries`, `LineSeries`, `AreaSeries`, `BaselineSeries`, `HistogramSeries`) and multi-pane layouts in the **[Live Widgetbook Demo](https://highlanderkev.github.io/lw_charts/)**.

## Features

- **Financial & Generic Time-Series**: `CandlestickSeries`, `BarSeries`, `LineSeries`, `AreaSeries`, `BaselineSeries`, and `HistogramSeries`, plus `WhitespaceData`, `SeriesMarker`, and `PriceLineOptions`.
- **Index-Based `TimeScale`**: Collapses market gaps naturally, supports `ChartTime.dateTime` and `ChartTime.numeric`, and culls rendering to the visible logical range (`O(visibleBars)`).
- **Auto-Scaling `PriceScale`**: Supports `normal`, `logarithmic`, and `percentage` modes, plus manual axis-drag scaling.
- **Multi-Pane & Streaming**: Synchronized panes (e.g. price + volume) via `ChartController` with `O(1)` live `update()` ticks.
- **Cross-Platform Gestures**: Mouse wheel zoom, hover crosshair, drag-to-pan, pinch-to-zoom, and double-tap `fitContent()`.

## Usage

```dart
import 'package:lw_charts/lw_charts.dart';

final controller = ChartController();
final candles = controller.addSeries(const CandlestickSeries(id: 'price'));
candles.setData([
  OhlcData(
    time: ChartTime.dateTime(DateTime.utc(2026, 1, 1)),
    open: 100,
    high: 106,
    low: 99,
    close: 104,
  ),
]);

InteractiveChart(
  controller: controller,
  theme: const InteractiveChartTheme.dark(),
)
```

## Development

Common development, testing, and example tasks are wrapped in the root [Makefile](Makefile). Run `make` (or `make help`) to list all available targets:

```sh
make get              # Install dependencies for the package and example/
make ci               # Run format-check, strict analyze, and tests
make format           # Format all Dart files
make analyze          # Run flutter analyze --fatal-infos on package and example/
make test             # Run unit and widget tests
make coverage         # Run tests with coverage output
make publish-dry-run  # Validate package for pub.dev without publishing
```

### Running the Widgetbook Example

```sh
make example-setup    # One-time: generate macOS and web runner files in example/
make run-macos        # Launch Widgetbook on macOS desktop
make run-web          # Launch Widgetbook in Chrome
```

### Git Hooks

Enable the repository's `pre-push` hook to run formatting, strict analysis, and tests before pushing:

```sh
git config core.hooksPath .githooks
```

### Releasing to pub.dev

Publishing is automated via [publish.yml](.github/workflows/publish.yml) using GitHub Actions OIDC, gated by a `pub.dev` GitHub Environment for manual approval, and followed by automatic GitHub Release creation:

1. **One-time setup:**
   - Publish the initial version once manually (`flutter pub publish`) if the package is not yet registered on `pub.dev`.
   - On `pub.dev` (**Admin → Automated publishing**), enable GitHub Actions for `highlanderkev/lw_charts` with tag pattern `v{{version}}` and environment `pub.dev`.
   - In GitHub (**Settings → Environments**), create an environment named `pub.dev` and add yourself as a required reviewer.
2. **Release a new version:**
   - Update `version` in `pubspec.yaml` and add release notes to `CHANGELOG.md`.
   - Tag and push (`git tag v0.1.0 && git push origin v0.1.0`), then approve the `publish` job in GitHub Actions.
