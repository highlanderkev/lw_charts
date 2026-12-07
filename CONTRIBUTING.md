# Contributing to `lw_charts`

Thank you for considering contributing to `lw_charts`! This guide covers how to set up your local environment, run checks, and submit pull requests.

## Prerequisites

- **Dart SDK:** `^3.14.0`
- **Flutter SDK:** `>=3.10.0`

## Getting Started

1. Fork the repository and clone your fork:

   ```sh
   git clone https://github.com/<your-username>/lw_charts.git
   cd lw_charts
   ```

2. Install dependencies for both the library and the Widgetbook example app:

   ```sh
   make get
   ```

3. Enable the repository's `pre-push` git hook so formatting, strict static analysis, and tests run automatically before pushing:

   ```sh
   git config core.hooksPath .githooks
   ```

## Developing with Widgetbook

The `example/` app uses Widgetbook so you can test chart series, themes, and multi-pane layouts visually:

```sh
make example-setup    # One-time: generate macOS and web runner files in example/
make run-macos        # Launch Widgetbook on macOS desktop
make run-web          # Launch Widgetbook in Chrome
```

When adding new series types, theme options, or layout features, consider adding or updating a Widgetbook story in `example/lib/stories/`.

## Code Quality & Testing

All pull requests must pass the CI checks in [.github/workflows/ci.yml](.github/workflows/ci.yml). You can run the full suite locally with:

```sh
make ci
```

This runs:
- **Formatting:** `dart format --output=none --set-exit-if-changed .` (auto-format with `make format`)
- **Static analysis:** `flutter analyze --fatal-infos` on both the root package and `example/`
- **Tests:** `flutter test`

### Guidelines

- **Keep `lib/` zero-dependency and Material-free:** Core library code should depend only on `package:flutter/widgets.dart` and Dart core libraries.
- **Document public APIs:** `analysis_options.yaml` enforces `public_member_api_docs`, `strict-casts`, `strict-inference`, and `strict-raw-types`.
- **Add tests:** Include unit or widget tests in `test/` for bug fixes and new features.

## Pull Request Process

1. Create a feature or fix branch from `main` (e.g., `feat/my-feature` or `fix/axis-ticks`).
2. Keep changes focused and ensure `make ci` passes with no warnings or infos.
3. Open a pull request against `main` with a clear description of the change and how it was tested.

## License

By contributing to `lw_charts`, you agree that your contributions will be licensed under the [BSD-3-Clause License](LICENSE).
