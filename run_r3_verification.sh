#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

echo "=== R3 FIGURE VERIFICATION ==="
python 02_methods/R/reviewer_validation/verify_r3_figures.py

echo
echo "=== R3 TABLE S2 VERIFICATION ==="
python 02_methods/R/reviewer_validation/verify_r3_table_s2.py

echo
echo "=== EXISTING FIGURE OUTPUT AUDIT ==="
bash run_figure_output_audit.sh

echo
echo "R3 RELEASE ARTIFACT VERIFICATION: PASS"
