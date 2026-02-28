#!/usr/bin/env bash
# =============================================================================
# scripts/check-db.sh
# Verify PostgreSQL connectivity and show database status.
# =============================================================================
# Usage:
#   ./scripts/check-db.sh
# =============================================================================

set -euo pipefail

PGHOST="${PGHOST:-$HOME/odoo-dev-postgres/run}"
PGPORT="${PGPORT:-5433}"
PGUSER="${PGUSER:-odoo}"
PGPASSWORD="${PGPASSWORD:-odoo}"

export PGPASSWORD

echo "============================================"
echo "  Odoo 19 Database Connectivity Check"
echo "============================================"
echo "  Host (socket): $PGHOST"
echo "  Port:          $PGPORT"
echo "  User:          $PGUSER"
echo ""

# Check PostgreSQL is reachable
if psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -c "SELECT version();" postgres &>/dev/null; then
    PG_VERSION=$(psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -t -c "SELECT version();" postgres | head -1 | xargs)
    echo "  [OK] PostgreSQL connected: $PG_VERSION"
else
    echo "  [FAIL] Cannot connect to PostgreSQL at $PGHOST:$PGPORT"
    echo ""
    echo "Troubleshooting:"
    echo "  1. Check that PostgreSQL is running"
    echo "  2. Verify the socket directory exists: ls $PGHOST"
    echo "  3. Source activate.sh: source activate.sh"
    exit 1
fi

echo ""
echo "Databases:"
psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -t \
    -c "SELECT datname, pg_size_pretty(pg_database_size(datname)) FROM pg_database WHERE datname NOT IN ('postgres','template0','template1') ORDER BY datname;" \
    postgres | grep -v "^$" | while read -r line; do
    echo "  $line"
done

echo ""
echo "All checks passed."
