#!/usr/bin/env bash
# =============================================================================
# scripts/test-all-modules.sh
# Run Odoo tests for every module found in the modules/ directory.
# =============================================================================
# Usage (called by Makefile):
#   ./scripts/test-all-modules.sh \
#       "<odoo_bin_command>" \
#       "<config_file>" \
#       "<addons_path>" \
#       "<db_name>" \
#       "<modules_dir>"
#
# Or directly:
#   ODOO_BIN="python3 ~/odoo19-src/odoo-bin"
#   ./scripts/test-all-modules.sh "$ODOO_BIN" odoo-test.conf \
#       "~/odoo19-src/addons,modules" odoo_test modules/
# =============================================================================

set -euo pipefail

ODOO_BIN="${1:?Usage: $0 <odoo_bin> <config> <addons_path> <db_name> <modules_dir>}"
CONFIG="${2:?Missing config file}"
ADDONS_PATH="${3:?Missing addons path}"
DB_NAME="${4:?Missing database name}"
MODULES_DIR="${5:?Missing modules directory}"

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PASS=0
FAIL=0
SKIP=0
FAILED_MODULES=()

echo ""
echo -e "${BLUE}======================================${NC}"
echo -e "${BLUE}  Odoo 19 — All Module Test Runner${NC}"
echo -e "${BLUE}======================================${NC}"
echo "  Config:    $CONFIG"
echo "  Database:  $DB_NAME"
echo "  Modules:   $MODULES_DIR"
echo ""

# Find all modules (directories containing __manifest__.py)
MODULES=()
while IFS= read -r manifest; do
    module_dir=$(dirname "$manifest")
    module_name=$(basename "$module_dir")
    # Skip hidden directories
    if [[ "$module_name" != .* ]]; then
        MODULES+=("$module_name")
    fi
done < <(find "$MODULES_DIR" -maxdepth 2 -name "__manifest__.py" | sort)

if [[ ${#MODULES[@]} -eq 0 ]]; then
    echo -e "${YELLOW}No modules found in $MODULES_DIR${NC}"
    exit 0
fi

echo "Found ${#MODULES[@]} module(s): ${MODULES[*]}"
echo ""

# Run tests for each module
for MODULE in "${MODULES[@]}"; do
    echo -e "${BLUE}--- Testing: $MODULE ---${NC}"
    
    if $ODOO_BIN \
        --config="$CONFIG" \
        --addons-path="$ADDONS_PATH" \
        -d "$DB_NAME" \
        -i "$MODULE" \
        --test-enable \
        --stop-after-init \
        --without-demo=all \
        2>&1 | grep -E "(ERROR|FAIL|OK|WARNING|Ran [0-9]+ test)"; then
        
        echo -e "${GREEN}    PASSED: $MODULE${NC}"
        ((PASS++))
    else
        echo -e "${RED}    FAILED: $MODULE${NC}"
        ((FAIL++))
        FAILED_MODULES+=("$MODULE")
    fi
    echo ""
done

# Summary
echo "========================================"
echo "  Test Summary"
echo "========================================"
echo -e "  ${GREEN}Passed: $PASS${NC}"
echo -e "  ${RED}Failed: $FAIL${NC}"
echo ""

if [[ $FAIL -gt 0 ]]; then
    echo -e "${RED}Failed modules:${NC}"
    for m in "${FAILED_MODULES[@]}"; do
        echo -e "  ${RED}✗ $m${NC}"
    done
    echo ""
    exit 1
else
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
fi
