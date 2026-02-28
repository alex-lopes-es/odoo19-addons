#!/usr/bin/env bash
# =============================================================================
# scripts/list-modules.sh
# List all custom modules with their version and installable status.
# =============================================================================
# Usage:
#   ./scripts/list-modules.sh
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULES_DIR="$(dirname "$SCRIPT_DIR")/modules"

echo ""
echo "Custom Modules in $MODULES_DIR"
echo "================================"
printf "%-35s %-20s %-12s\n" "Module" "Version" "Installable"
echo "-------------------------------------------------------------------"

found=0
while IFS= read -r manifest; do
    module_dir=$(dirname "$manifest")
    module_name=$(basename "$module_dir")
    
    # Skip hidden dirs
    [[ "$module_name" == .* ]] && continue
    
    # Extract version and installable from manifest (simple grep)
    version=$(grep -E "^\s+'version'" "$manifest" 2>/dev/null | \
        grep -oE "'[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+'" | \
        tr -d "'" | head -1)
    version="${version:-unknown}"
    
    installable=$(grep -E "^\s+'installable'" "$manifest" 2>/dev/null | \
        grep -oE "(True|False)" | head -1)
    installable="${installable:-unknown}"
    
    printf "%-35s %-20s %-12s\n" "$module_name" "$version" "$installable"
    ((found++))
done < <(find "$MODULES_DIR" -maxdepth 2 -name "__manifest__.py" | sort)

echo ""
if [[ $found -eq 0 ]]; then
    echo "No modules found. Create one with: make scaffold MODULE=my_module"
else
    echo "Total: $found module(s)"
fi
echo ""
