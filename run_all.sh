#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

bash 02_methods/reference_data/prepare_ncbi_reference.sh

Rscript --vanilla 02_methods/R/run_nm2_pipeline.R
