.PHONY: help get format format-check analyze test coverage ci publish-dry-run publish example-setup run-macos run-web build-macos build-web clean

.DEFAULT_GOAL := help

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

get: ## Install dependencies for package and example
	flutter pub get
	cd example && flutter pub get

format: ## Format all Dart files
	dart format .

format-check: ## Check Dart formatting without modifying files
	dart format --output=none --set-exit-if-changed .

analyze: ## Run strict static analysis on package and example
	flutter analyze --fatal-infos
	cd example && flutter analyze --fatal-infos

test: ## Run unit and widget tests
	flutter test

coverage: ## Run tests and generate coverage report
	flutter test --coverage

ci: format-check analyze test ## Run all CI checks locally

publish-dry-run: ## Validate package for pub.dev without publishing
	flutter pub publish --dry-run

publish: ## Publish package to pub.dev
	flutter pub publish

example-setup: ## Generate macOS and web runner files in example/
	cd example && flutter create . --platforms=macos,web

run-macos: ## Run the example app on macOS desktop
	cd example && flutter run -d macos

run-web: ## Run the example app in Chrome
	cd example && flutter run -d chrome

build-macos: ## Build the example app for macOS
	cd example && flutter build macos

build-web: ## Build the example app for web
	cd example && flutter build web

clean: ## Clean build artifacts in package and example
	flutter clean
	cd example && flutter clean
