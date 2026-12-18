#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

export NM2_ROOT="$ROOT"

echo "=== REGENERATE FIGURE 4 ==="
Rscript --vanilla \
    02_methods/R/figure_generation/figure4_cross_condition_panel.R

echo
echo "=== REGENERATE FIGURE 6 ==="
Rscript --vanilla \
    02_methods/R/figure_generation/figure6_variance_disentanglement.R

echo
echo "=== EXPORT CANONICAL TIFF FIGURES ==="
bash 02_methods/R/figure_generation/export_r3_canonical_figures.sh

echo
echo "=== VERIFY R3 RELEASE ARTIFACTS ==="
bash run_r3_verification.sh

echo
echo "R3 REGENERATION AND VERIFICATION: PASS"
