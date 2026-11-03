.PHONY: help install start

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'

install: ## Install dependencies (Xcode Command Line Tools, signing identity)
	@xcode-select -p >/dev/null 2>&1 || xcode-select --install
	./signing-setup.sh

start: ## Build, install into ~/Applications and start the app
	./build.sh --install
