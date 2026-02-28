#!/usr/bin/env bash
# =============================================================================
# scripts/new-module.sh
# Interactive helper to create a new Odoo 19 module with a correct structure.
# =============================================================================
# Usage:
#   ./scripts/new-module.sh <module_name>
#
# Example:
#   ./scripts/new-module.sh my_custom_module
#
# This script:
#   1. Validates the module name
#   2. Runs odoo-bin scaffold to generate the skeleton
#   3. Rewrites the manifest with Odoo 19 format
#   4. Creates a proper test file using TransactionCase
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
MODULES_DIR="$REPO_DIR/modules"
ODOO_BIN="$HOME/odoo19-venv/bin/python3 $HOME/odoo19-src/odoo-bin"
ODOO_VENV="$HOME/odoo19-venv"

# --- Colors ---
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

MODULE_NAME="${1:-}"

if [[ -z "$MODULE_NAME" ]]; then
    echo -e "${RED}ERROR: Module name required.${NC}"
    echo "Usage: $0 <module_name>"
    echo "Example: $0 my_custom_module"
    exit 1
fi

# Validate module name (must be valid Python identifier, lowercase with underscores)
if ! echo "$MODULE_NAME" | grep -qE '^[a-z][a-z0-9_]*$'; then
    echo -e "${RED}ERROR: Invalid module name '$MODULE_NAME'.${NC}"
    echo "Module names must:"
    echo "  - Start with a lowercase letter"
    echo "  - Contain only lowercase letters, digits, and underscores"
    echo "  - Example: my_module, account_extension_v2"
    exit 1
fi

MODULE_DIR="$MODULES_DIR/$MODULE_NAME"

if [[ -d "$MODULE_DIR" ]]; then
    echo -e "${RED}ERROR: Module '$MODULE_NAME' already exists at $MODULE_DIR${NC}"
    exit 1
fi

echo -e "${BLUE}==> Creating module '$MODULE_NAME'...${NC}"

# Step 1: Scaffold
echo "  Scaffolding..."
$ODOO_BIN scaffold "$MODULE_NAME" "$MODULES_DIR/" 2>&1 || true

# Step 2: Rewrite manifest to Odoo 19 format
echo "  Writing manifest..."
cat > "$MODULE_DIR/__manifest__.py" << EOF
# -*- coding: utf-8 -*-
{
    'name': '$(echo "$MODULE_NAME" | tr '_' ' ' | sed 's/\b\(.\)/\u\1/g')',
    'version': '19.0.1.0.0',
    'summary': 'Short one-line summary',
    'description': """
$(echo "$MODULE_NAME" | tr '_' ' ' | sed 's/\b\(.\)/\u\1/g')
===============================
Long description of the module.
    """,
    'author': '$(git -C "$REPO_DIR" config user.name 2>/dev/null || echo "Your Name")',
    'website': '',
    'license': 'LGPL-3',
    'category': 'Uncategorized',
    'depends': ['base'],
    'data': [
        'security/ir.model.access.csv',
    ],
    'demo': [],
    'installable': True,
    'auto_install': False,
    'application': False,
}
EOF

# Step 3: Create security directory and access file
mkdir -p "$MODULE_DIR/security"
cat > "$MODULE_DIR/security/ir.model.access.csv" << EOF
id,name,model_id:id,group_id:id,perm_read,perm_write,perm_create,perm_unlink
EOF

# Step 4: Create tests directory with TransactionCase
mkdir -p "$MODULE_DIR/tests"
cat > "$MODULE_DIR/tests/__init__.py" << EOF
# -*- coding: utf-8 -*-
from . import test_${MODULE_NAME}
EOF

cat > "$MODULE_DIR/tests/test_${MODULE_NAME}.py" << EOF
# -*- coding: utf-8 -*-
"""Tests for the $MODULE_NAME module."""

from odoo.tests.common import TransactionCase


class Test$(echo "$MODULE_NAME" | tr '_' ' ' | sed 's/\b\(.\)/\u\1/g' | tr -d ' ')(TransactionCase):
    """Test suite for $MODULE_NAME."""

    def setUp(self):
        """Set up test fixtures."""
        super().setUp()

    def test_module_loads(self):
        """Verify the module loads correctly."""
        # This test confirms the module can be installed without errors.
        # Replace with meaningful assertions as you build out your module.
        self.assertTrue(True, "Module should load successfully")
EOF

echo -e "${GREEN}==> Module '$MODULE_NAME' created at $MODULE_DIR${NC}"
echo ""
echo "Next steps:"
echo "  1. Edit $MODULE_DIR/__manifest__.py"
echo "  2. Add models in $MODULE_DIR/models/"
echo "  3. Write tests in $MODULE_DIR/tests/"
echo "  4. make install-module MODULE=$MODULE_NAME"
echo "  5. make test-module MODULE=$MODULE_NAME"
