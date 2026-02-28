#!/usr/bin/env bash
# =============================================================================
# setup.sh — One-Time System Setup for Odoo 19 Development
# =============================================================================
# This script installs system-level dependencies and configures the environment.
# Run this ONCE on a fresh Ubuntu 24.04 / WSL2 machine.
#
# Usage:
#   chmod +x setup.sh
#   ./setup.sh
#
# What this script does:
#   1. Updates apt and installs system packages
#   2. Installs Python build dependencies
#   3. Verifies the Python venv at ~/odoo19-venv
#   4. Creates required runtime directories
#   5. Initializes the Odoo development database
#
# IMPORTANT: Run as your regular user (not root). The script will use sudo
# only where strictly necessary.
# =============================================================================

set -euo pipefail

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

info()    { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[OK]${NC}   $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ODOO_VENV="$HOME/odoo19-venv"
ODOO_SRC="$HOME/odoo19-src"
ODOO_ADDONS_DIR="$SCRIPT_DIR"

echo "============================================================"
echo "  Odoo 19 Development Environment Setup"
echo "  Host: $(hostname)"
echo "  User: $(whoami)"
echo "  Date: $(date)"
echo "============================================================"
echo ""

# =============================================================================
# 1. System Package Installation
# =============================================================================
info "Step 1: Installing system packages..."

sudo apt-get update -qq

PACKAGES=(
    # Build essentials
    build-essential
    python3-dev
    python3-pip
    python3-venv
    # PostgreSQL client tools
    postgresql-client
    libpq-dev
    # Odoo system dependencies
    libxml2-dev
    libxslt1-dev
    libldap2-dev
    libsasl2-dev
    libssl-dev
    libjpeg-dev
    libfreetype6-dev
    zlib1g-dev
    # wkhtmltopdf for PDF reports
    wkhtmltopdf
    # Node.js for LESS/SCSS compilation (optional but useful)
    nodejs
    npm
    # Git
    git
    # Utilities
    curl
    wget
    jq
)

sudo apt-get install -y --no-install-recommends "${PACKAGES[@]}" 2>&1 | \
    grep -E "(Installing|Unpacking|already)" || true

success "System packages installed"

# =============================================================================
# 2. Verify Python Virtual Environment
# =============================================================================
info "Step 2: Verifying Python virtual environment..."

if [[ ! -f "$ODOO_VENV/bin/activate" ]]; then
    warn "venv not found at $ODOO_VENV, creating..."
    python3 -m venv "$ODOO_VENV"
    success "Created venv at $ODOO_VENV"
else
    success "venv exists at $ODOO_VENV"
fi

# Activate and check
# shellcheck disable=SC1091
source "$ODOO_VENV/bin/activate"
PYTHON_VERSION=$(python3 --version)
success "Python: $PYTHON_VERSION"

# =============================================================================
# 3. Install/Verify Python Dependencies
# =============================================================================
info "Step 3: Verifying Odoo Python dependencies..."

if [[ -f "$ODOO_SRC/requirements.txt" ]]; then
    pip install --quiet --upgrade pip
    pip install --quiet -r "$ODOO_SRC/requirements.txt"
    success "Odoo requirements installed"
else
    warn "requirements.txt not found at $ODOO_SRC — skipping"
fi

# Install development tools
pip install --quiet ruff pylint

success "Development tools (ruff, pylint) installed"

# =============================================================================
# 4. Verify Odoo Source
# =============================================================================
info "Step 4: Verifying Odoo 19 source..."

if [[ ! -f "$ODOO_SRC/odoo-bin" ]]; then
    error "Odoo source not found at $ODOO_SRC. Please clone first:
    git clone --depth=1 --branch 19.0 https://github.com/odoo/odoo.git ~/odoo19-src"
fi

# Ensure odoo is importable from the venv
if ! python3 -c "import odoo" 2>/dev/null; then
    info "Adding Odoo source to venv path..."
    echo "$ODOO_SRC" > "$ODOO_VENV/lib/python3.12/site-packages/odoo19.pth" 2>/dev/null || \
    echo "$ODOO_SRC" > "$ODOO_VENV/lib/$(ls "$ODOO_VENV/lib/")/site-packages/odoo19.pth"
fi

if python3 -c "import odoo" 2>/dev/null; then
    success "Odoo importable from venv"
else
    warn "Could not import odoo — check ~/odoo19-venv/lib/*/site-packages/odoo19.pth"
fi

# =============================================================================
# 5. Create Runtime Directories
# =============================================================================
info "Step 5: Creating runtime directories..."

mkdir -p \
    "$ODOO_ADDONS_DIR/.odoo-data/filestore" \
    "$ODOO_ADDONS_DIR/.odoo-test-data/filestore"

success "Runtime directories created"

# =============================================================================
# 6. Verify PostgreSQL Connectivity
# =============================================================================
info "Step 6: Verifying PostgreSQL connection..."

PGHOST="$HOME/odoo-dev-postgres/run"
PGPORT=5433

if psql -h "$PGHOST" -p "$PGPORT" -U odoo -c "SELECT 1;" postgres &>/dev/null; then
    success "PostgreSQL connection OK (unix socket: $PGHOST port $PGPORT)"
else
    warn "Cannot connect to PostgreSQL at $PGHOST:$PGPORT"
    warn "Make sure your PostgreSQL instance is running:"
    warn "  Check ~/odoo-dev-postgres/ for startup scripts"
fi

# =============================================================================
# 7. Create Development Database
# =============================================================================
info "Step 7: Initializing development databases..."

for DB in odoo_dev odoo_test; do
    if psql -h "$PGHOST" -p "$PGPORT" -U odoo -lqt 2>/dev/null | cut -d \| -f 1 | grep -qw "$DB"; then
        success "Database '$DB' already exists"
    else
        createdb -h "$PGHOST" -p "$PGPORT" -U odoo "$DB" 2>/dev/null && \
            success "Created database '$DB'" || \
            warn "Could not create database '$DB' (may already exist or PostgreSQL not running)"
    fi
done

# =============================================================================
# Done
# =============================================================================
echo ""
echo "============================================================"
echo -e "  ${GREEN}Setup complete!${NC}"
echo "============================================================"
echo ""
echo "Next steps:"
echo "  1. source activate.sh        # Activate the environment"
echo "  2. make init                 # Initialize Odoo database"
echo "  3. make start                # Start the development server"
echo "  4. Open http://localhost:8069"
echo ""
