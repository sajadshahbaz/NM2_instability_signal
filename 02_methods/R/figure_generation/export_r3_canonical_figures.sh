#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$ROOT"

export_figure() {
    local pdf="$1"
    local output="$2"

    test -s "$pdf" || {
        echo "ERROR: Missing source PDF: $pdf" >&2
        exit 1
    }

    local tmpdir
    tmpdir="$(mktemp -d)"
    trap 'rm -rf "$tmpdir"' RETURN

    pdftoppm \
        -f 1 -singlefile \
        -r 300 \
        -tiff -tiffcompression lzw \
        "$pdf" "$tmpdir/figure"

    test -s "$tmpdir/figure.tif"

    cp "$tmpdir/figure.tif" "$output"
    echo "EXPORTED: $output"

    rm -rf "$tmpdir"
    trap - RETURN
}

export_figure \
    "04_results/figure4_mixed_real_and_control_conditions_LOCKED/Figure4_R3_corrected.pdf" \
    "03_figures/main/Fig4_cross_condition_specificity.tif"

export_figure \
    "04_results/figure6_variance_disentanglement_FINAL/Figure6_R3_descriptive.pdf" \
    "03_figures/main/Fig6_variance_disentanglement.tiff"

python 02_methods/R/reviewer_validation/verify_r3_figures.py

echo "R3 CANONICAL FIGURE EXPORT: PASS"
