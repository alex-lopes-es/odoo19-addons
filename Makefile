# =============================================================================
# Makefile — Odoo 19 Multi-Module Development
# =============================================================================
# Usage:
#   make <target> [MODULE=module_name]
#
# Prerequisites:
#   source activate.sh    (must be done first in your shell session)
#
# Common workflows:
#   make init                        # Initialize database
#   make start                       # Start dev server
#   make test                        # Run all module tests
#   make test-module MODULE=mymod    # Test a specific module
#   make scaffold MODULE=mymod       # Create a new module
#   make lint MODULE=mymod           # Lint a specific module
# =============================================================================

# --- Configuration ---
SHELL := /bin/bash

# Resolve paths relative to this Makefile's location
REPO_DIR     := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
ODOO_SRC     := $(HOME)/odoo19-src
ODOO_BIN     := $(HOME)/odoo19-venv/bin/python3 $(HOME)/odoo19-src/odoo-bin
ODOO_VENV    := $(HOME)/odoo19-venv
MODULES_DIR  := $(REPO_DIR)modules

# Database settings (matches odoo.conf)
DB_HOST      := $(HOME)/odoo-dev-postgres/run
DB_PORT      := 5433
DB_USER      := odoo
DB_PASSWORD  := odoo
DB_NAME      := odoo_dev
DB_TEST_NAME := odoo_test

# Addons path (matches odoo.conf)
ADDONS_PATH  := $(ODOO_SRC)/addons,$(ODOO_SRC)/odoo/addons,$(MODULES_DIR)

# Configs
ODOO_CONF      := $(REPO_DIR)odoo.conf
ODOO_TEST_CONF := $(REPO_DIR)odoo-test.conf

# Module to operate on (override with MODULE=name on CLI)
MODULE ?= example_module

# Colours
BOLD  := \033[1m
RESET := \033[0m
GREEN := \033[0;32m
BLUE  := \033[0;34m

.DEFAULT_GOAL := help

# =============================================================================
# Help
# =============================================================================
.PHONY: help
help:
	@echo ""
	@printf "$(BOLD)Odoo 19 Development Makefile$(RESET)\n"
	@echo "=============================="
	@echo ""
	@printf "$(BOLD)Setup & Lifecycle:$(RESET)\n"
	@printf "  $(GREEN)init$(RESET)              Initialize the development database\n"
	@printf "  $(GREEN)start$(RESET)             Start the Odoo development server\n"
	@printf "  $(GREEN)stop$(RESET)              Stop the running Odoo server\n"
	@printf "  $(GREEN)logs$(RESET)              Tail Odoo server logs\n"
	@printf "  $(GREEN)shell$(RESET)             Open Odoo interactive shell\n"
	@echo ""
	@printf "$(BOLD)Module Operations:$(RESET)\n"
	@printf "  $(GREEN)scaffold$(RESET)          Scaffold a new module: make scaffold MODULE=my_mod\n"
	@printf "  $(GREEN)install-module$(RESET)    Install a module into dev DB: make install-module MODULE=my_mod\n"
	@printf "  $(GREEN)upgrade-module$(RESET)    Upgrade a module: make upgrade-module MODULE=my_mod\n"
	@echo ""
	@printf "$(BOLD)Testing:$(RESET)\n"
	@printf "  $(GREEN)test$(RESET)              Run tests for example_module (default)\n"
	@printf "  $(GREEN)test-module$(RESET)       Run tests for MODULE: make test-module MODULE=my_mod\n"
	@printf "  $(GREEN)test-all$(RESET)          Run tests for ALL modules in modules/\n"
	@echo ""
	@printf "$(BOLD)Code Quality:$(RESET)\n"
	@printf "  $(GREEN)lint$(RESET)              Lint MODULE with ruff: make lint MODULE=my_mod\n"
	@printf "  $(GREEN)lint-all$(RESET)          Lint all modules\n"
	@printf "  $(GREEN)format$(RESET)            Auto-format MODULE with ruff: make format MODULE=my_mod\n"
	@echo ""
	@printf "$(BOLD)Database:$(RESET)\n"
	@printf "  $(GREEN)db-create$(RESET)         Create dev and test databases\n"
	@printf "  $(GREEN)db-drop$(RESET)           Drop the dev database (DESTRUCTIVE)\n"
	@printf "  $(GREEN)db-reset$(RESET)          Drop and re-init the dev database\n"
	@printf "  $(GREEN)db-psql$(RESET)           Open psql shell to dev database\n"
	@echo ""
	@printf "Use MODULE=<name> to specify a target module. Default: $(MODULE)\n"
	@echo ""

# =============================================================================
# Init: Initialize the development database with Odoo base
# =============================================================================
.PHONY: init
init:
	@echo -e "$(BLUE)==> Initializing Odoo development database: $(DB_NAME)$(RESET)"
	$(ODOO_BIN) \
		--config=$(ODOO_CONF) \
		--addons-path=$(ADDONS_PATH) \
		-d $(DB_NAME) \
		-i base \
		--stop-after-init \
		--without-demo=all
	@echo -e "$(GREEN)==> Database initialized. Run 'make start' to launch.$(RESET)"

# =============================================================================
# Start: Launch the Odoo development server
# =============================================================================
.PHONY: start
start:
	@echo -e "$(BLUE)==> Starting Odoo 19 development server...$(RESET)"
	@echo -e "     Access: http://localhost:8069"
	@echo -e "     Stop with Ctrl+C or 'make stop'"
	$(ODOO_BIN) \
		--config=$(ODOO_CONF) \
		--addons-path=$(ADDONS_PATH) \
		-d $(DB_NAME) \
		--dev=reload,qweb,werkzeug,xml

# =============================================================================
# Stop: Kill running Odoo server process
# =============================================================================
.PHONY: stop
stop:
	@echo -e "$(BLUE)==> Stopping Odoo server...$(RESET)"
	@pkill -f "odoo-bin" 2>/dev/null && echo "Stopped." || echo "No Odoo process found."

# =============================================================================
# Logs: Tail Odoo log output
# =============================================================================
.PHONY: logs
logs:
	@echo -e "$(BLUE)==> Tailing Odoo logs (Ctrl+C to stop)...$(RESET)"
	@tail -f /tmp/odoo-dev.log 2>/dev/null || \
		echo "No log file found. Odoo logs to stdout by default — use 'make start' to see live output."

# =============================================================================
# Shell: Open an Odoo interactive Python shell
# =============================================================================
.PHONY: shell
shell:
	@echo -e "$(BLUE)==> Opening Odoo shell on database: $(DB_NAME)$(RESET)"
	$(ODOO_BIN) \
		shell \
		--config=$(ODOO_CONF) \
		--addons-path=$(ADDONS_PATH) \
		-d $(DB_NAME)

# =============================================================================
# Scaffold: Generate a new module skeleton
# =============================================================================
.PHONY: scaffold
scaffold:
	@if [ -z "$(MODULE)" ]; then \
		echo "ERROR: Specify module name: make scaffold MODULE=my_module_name"; \
		exit 1; \
	fi
	@echo -e "$(BLUE)==> Scaffolding module '$(MODULE)' in $(MODULES_DIR)/$(RESET)"
	$(HOME)/odoo19-venv/bin/python3 $(HOME)/odoo19-src/odoo-bin \
		scaffold $(MODULE) $(MODULES_DIR)/
	@echo -e "$(GREEN)==> Module '$(MODULE)' created at $(MODULES_DIR)/$(MODULE)/$(RESET)"

# =============================================================================
# Install Module: Install a module into the development database
# =============================================================================
.PHONY: install-module
install-module:
	@echo -e "$(BLUE)==> Installing module '$(MODULE)' into database '$(DB_NAME)'...$(RESET)"
	$(ODOO_BIN) \
		--config=$(ODOO_CONF) \
		--addons-path=$(ADDONS_PATH) \
		-d $(DB_NAME) \
		-i $(MODULE) \
		--stop-after-init
	@echo -e "$(GREEN)==> Module '$(MODULE)' installed.$(RESET)"

# =============================================================================
# Upgrade Module: Upgrade an already-installed module
# =============================================================================
.PHONY: upgrade-module
upgrade-module:
	@echo -e "$(BLUE)==> Upgrading module '$(MODULE)' in database '$(DB_NAME)'...$(RESET)"
	$(ODOO_BIN) \
		--config=$(ODOO_CONF) \
		--addons-path=$(ADDONS_PATH) \
		-d $(DB_NAME) \
		-u $(MODULE) \
		--stop-after-init
	@echo -e "$(GREEN)==> Module '$(MODULE)' upgraded.$(RESET)"

# =============================================================================
# Test: Run tests for the default example_module
# =============================================================================
.PHONY: test
test:
	@echo -e "$(BLUE)==> Running tests for module 'example_module'...$(RESET)"
	$(HOME)/odoo19-venv/bin/python3 $(HOME)/odoo19-src/odoo-bin \
		--config=$(ODOO_TEST_CONF) \
		--addons-path=$(ADDONS_PATH) \
		-d $(DB_TEST_NAME) \
		-u example_module \
		--test-enable \
		--stop-after-init \
		--without-demo=all \
		--log-level=test \
		--log-handler=odoo.addons.example_module:DEBUG \
		--test-tags "/example_module"
	@echo -e "$(GREEN)==> Tests complete.$(RESET)"

# =============================================================================
# Test Module: Run tests for a specified MODULE
# =============================================================================
.PHONY: test-module
test-module:
	@echo -e "$(BLUE)==> Running tests for module '$(MODULE)'...$(RESET)"
	$(HOME)/odoo19-venv/bin/python3 $(HOME)/odoo19-src/odoo-bin \
		--config=$(ODOO_TEST_CONF) \
		--addons-path=$(ADDONS_PATH) \
		-d $(DB_TEST_NAME) \
		-u $(MODULE) \
		--test-enable \
		--stop-after-init \
		--without-demo=all \
		--log-level=test \
		--log-handler=odoo.addons.$(MODULE):DEBUG \
		--test-tags "/$(MODULE)"
	@echo -e "$(GREEN)==> Tests for '$(MODULE)' complete.$(RESET)"

# =============================================================================
# Test All: Run tests for every module in modules/
# =============================================================================
.PHONY: test-all
test-all:
	@echo -e "$(BLUE)==> Running tests for all modules...$(RESET)"
	@$(REPO_DIR)scripts/test-all-modules.sh \
		"$(HOME)/odoo19-venv/bin/python3 $(HOME)/odoo19-src/odoo-bin" \
		"$(ODOO_TEST_CONF)" \
		"$(ADDONS_PATH)" \
		"$(DB_TEST_NAME)" \
		"$(MODULES_DIR)"

# =============================================================================
# Lint: Lint a specific module with ruff
# =============================================================================
.PHONY: lint
lint:
	@echo -e "$(BLUE)==> Linting module '$(MODULE)'...$(RESET)"
	@if [ ! -d "$(MODULES_DIR)/$(MODULE)" ]; then \
		echo "ERROR: Module '$(MODULE)' not found at $(MODULES_DIR)/$(MODULE)"; \
		exit 1; \
	fi
	$(ODOO_VENV)/bin/ruff check $(MODULES_DIR)/$(MODULE)/
	@echo -e "$(GREEN)==> Lint passed for '$(MODULE)'.$(RESET)"

# =============================================================================
# Lint All: Lint all modules
# =============================================================================
.PHONY: lint-all
lint-all:
	@echo -e "$(BLUE)==> Linting all modules in $(MODULES_DIR)/...$(RESET)"
	$(ODOO_VENV)/bin/ruff check $(MODULES_DIR)/
	@echo -e "$(GREEN)==> All lints passed.$(RESET)"

# =============================================================================
# Format: Auto-format a module with ruff
# =============================================================================
.PHONY: format
format:
	@echo -e "$(BLUE)==> Formatting module '$(MODULE)'...$(RESET)"
	$(ODOO_VENV)/bin/ruff format $(MODULES_DIR)/$(MODULE)/
	@echo -e "$(GREEN)==> Format complete.$(RESET)"

# =============================================================================
# Database targets
# =============================================================================
.PHONY: db-create
db-create:
	@echo -e "$(BLUE)==> Creating databases...$(RESET)"
	@createdb -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) $(DB_NAME) 2>/dev/null && \
		echo "Created: $(DB_NAME)" || echo "Already exists: $(DB_NAME)"
	@createdb -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) $(DB_TEST_NAME) 2>/dev/null && \
		echo "Created: $(DB_TEST_NAME)" || echo "Already exists: $(DB_TEST_NAME)"

.PHONY: db-drop
db-drop:
	@echo -e "\033[0;31mWARNING: This will DROP database '$(DB_NAME)'. Press Ctrl+C to cancel.\033[0m"
	@sleep 3
	@dropdb -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) --if-exists $(DB_NAME)
	@echo "Dropped: $(DB_NAME)"

.PHONY: db-reset
db-reset: db-drop init
	@echo -e "$(GREEN)==> Database reset complete.$(RESET)"

.PHONY: db-psql
db-psql:
	@echo -e "$(BLUE)==> Opening psql to '$(DB_NAME)'...$(RESET)"
	@PGPASSWORD=$(DB_PASSWORD) psql -h $(DB_HOST) -p $(DB_PORT) -U $(DB_USER) $(DB_NAME)
