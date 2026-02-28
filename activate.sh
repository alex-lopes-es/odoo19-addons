#!/usr/bin/env bash
# =============================================================================
# activate.sh — Activate the Odoo 19 Development Environment
# =============================================================================
# Usage:
#   source activate.sh
#
# This script sets up all required environment variables and activates the
# Python virtual environment. It MUST be sourced (not executed) so that the
# variables persist in your current shell.
#
# Example:
#   cd ~/odoo19-addons
#   source activate.sh
#
# After sourcing, you can run:
#   odoo-bin --help
#   make start
#   make test-module MODULE=example_module
# =============================================================================

# Guard: ensure we are being sourced, not executed
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "ERROR: activate.sh must be SOURCED, not executed."
    echo "Run: source activate.sh"
    exit 1
fi

# --- Resolve the directory containing this script ---
ODOO_ADDONS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Activating Odoo 19 development environment..."

# --- PATH ---
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"

# --- PostgreSQL / Odoo DB connection ---
export PGHOST="$HOME/odoo-dev-postgres/run"
export PGPORT=5433
export PGUSER=odoo
export PGPASSWORD=odoo

# --- Shared Libraries (portable PostgreSQL) ---
export LD_LIBRARY_PATH="$HOME/postgres-portable/usr/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}"

# --- Virtual Environment ---
export VIRTUAL_ENV="$HOME/odoo19-venv"
export PATH="$VIRTUAL_ENV/bin:$PATH"

# Activate the venv properly (sets PS1, etc.)
if [[ -f "$VIRTUAL_ENV/bin/activate" ]]; then
    # shellcheck disable=SC1091
    source "$VIRTUAL_ENV/bin/activate"
    echo "    [OK] Python venv: $VIRTUAL_ENV"
else
    echo "    [WARN] venv not found at $VIRTUAL_ENV — did you run setup.sh?"
fi

# --- Odoo Source ---
export ODOO_SRC="$HOME/odoo19-src"
export ODOO_BIN="$ODOO_SRC/odoo-bin"

# --- Custom Addons ---
export ODOO_ADDONS_PATH="$ODOO_SRC/addons,$ODOO_SRC/odoo/addons,$ODOO_ADDONS_DIR/modules"

# --- Project root convenience variable ---
export ODOO_PROJECT_DIR="$ODOO_ADDONS_DIR"

# --- Verify key binaries ---
if [[ -x "$ODOO_BIN" ]]; then
    echo "    [OK] odoo-bin: $ODOO_BIN"
else
    echo "    [WARN] odoo-bin not found at $ODOO_BIN — check ODOO_SRC"
fi

if command -v psql &>/dev/null; then
    echo "    [OK] psql: $(command -v psql)"
else
    echo "    [WARN] psql not in PATH — PostgreSQL tools may be unavailable"
fi

# --- Auto-start PostgreSQL if not already running ---
PGCTL="$HOME/bin/pg_ctl"
PGDATA="$HOME/odoo-dev-postgres/data"
PGLOG="$HOME/odoo-dev-postgres/postgres.log"
if [[ -x "$PGCTL" && -d "$PGDATA" ]]; then
    if ! "$PGCTL" -D "$PGDATA" status &>/dev/null; then
        echo "    [OK] Starting PostgreSQL..."
        "$PGCTL" -D "$PGDATA" -l "$PGLOG" start -o "-k $HOME/odoo-dev-postgres/run -p 5433" &>/dev/null
        sleep 1
        if "$PGCTL" -D "$PGDATA" status &>/dev/null; then
            echo "    [OK] PostgreSQL started (port $PGPORT)"
        else
            echo "    [WARN] PostgreSQL failed to start — check $PGLOG"
        fi
    else
        echo "    [OK] PostgreSQL already running (port $PGPORT)"
    fi
else
    echo "    [WARN] pg_ctl or PGDATA not found — PostgreSQL not started automatically"
fi

echo ""
echo "Environment ready. Key variables:"
echo "  ODOO_SRC         = $ODOO_SRC"
echo "  ODOO_ADDONS_PATH = $ODOO_ADDONS_PATH"
echo "  VIRTUAL_ENV      = $VIRTUAL_ENV"
echo "  PGHOST           = $PGHOST  (port $PGPORT)"
echo ""
echo "Quick commands:"
echo "  make start                     # Start Odoo dev server"
echo "  make test-module MODULE=<name> # Test a specific module"
echo "  make scaffold MODULE=<name>    # Create a new module scaffold"
echo "  make shell                     # Open Odoo shell"
