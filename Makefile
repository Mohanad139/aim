.PHONY: app-release build clean lint lint-fix test test-all check help

.DEFAULT_GOAL := help

PROJECT := aim.xcodeproj
SCHEME := aim
CONFIGURATION := Debug
DESTINATION := generic/platform=iOS Simulator
TEST_DESTINATION ?= platform=iOS Simulator,name=iPhone 17 Pro,OS=latest
UNIT_TEST_TARGET ?= aimTests

help: ## Show this help message
	@echo "Available commands:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'

build: ## Build the app for the iOS Simulator
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIGURATION) -destination '$(DESTINATION)' CODE_SIGNING_ALLOWED=NO build

app-release: ## Bump the iOS version and trigger Xcode Cloud (VERSION=x.y.z)
	@VERSION='$(VERSION)' ./scripts/release-app.sh

clean: ## Clean build artifacts
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) clean

lint: ## Check Swift formatting
	swift-format lint --recursive .

lint-fix: ## Fix Swift formatting issues
	swift-format format --recursive --in-place .

test: ## Run unit tests
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIGURATION) -destination '$(TEST_DESTINATION)' CODE_SIGNING_ALLOWED=NO test -only-testing:$(UNIT_TEST_TARGET)

test-all: ## Run all tests, including UI tests
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIGURATION) -destination '$(TEST_DESTINATION)' CODE_SIGNING_ALLOWED=NO test

check: ## Run lint and build
	$(MAKE) lint
	$(MAKE) build
