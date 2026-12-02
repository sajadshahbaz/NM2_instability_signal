# Historical GAM contrast-generation provenance

## Scope

This directory preserves two unchanged historical DTC-FSF auxiliary
timepoint-DE scripts:

- `run_tp.R`: historical execution and output-writing procedure
- `tp.R`: treatment-timepoint contrast generation and filtering

These scripts document the original generating procedure associated with
the GAM contrast table used in NM2. They are not part of the locked
DTC-FSF publication core or the NM2 master runner.

## Historical inputs and execution

The historical runner requires:

- `DTCFSF_VST_PATH`: VST expression matrix
- `DTCFSF_META_PATH`: sample metadata
- `DTCFSF_ROOT_OUT`: output directory
- Historical `modules/paths.R` and `modules/utils.R`

The runner matches expression samples to metadata, aligns sample order,
constructs experimental blocks, and invokes `tp_run_block()` for each block.

The historical output is:

`timepoint_profiles_method/TP_all_tests_method.tsv`

The runner also writes significant-test and skipped-comparison tables.

## Contrast generation and eligibility

Within each block and condition, each treatment timepoint is compared
with the corresponding controls.

For each contrast:

1. Require at least two controls and two treatment samples.
2. Select the corresponding expression columns.
3. Calculate gene-wise variance across the selected samples.
4. Retain genes satisfying `is.finite(variance) & variance > 0`.
5. Require at least 50 eligible genes.
6. Fit `limma::lmFit()` with an intercept and treatment indicator.
7. Apply `limma::eBayes()` and extract results using `topTable()`.

The historical runner specifies FDR cutoff 0.05 and minimum effect 0.3.
The adaptive effect threshold is:

`max(median(abs(logFC)) + mad(abs(logFC)), 0.3)`

Significance calls additionally require adjusted P <= 0.05.
These significance thresholds do not determine contrast eligibility.

## Independent reconstruction supplied with NM2

Run from the repository root:

`python 02_methods/R/reviewer_validation/05_gam_contrast_reconstruction.py`

This reconstructs the treatment-minus-control coefficients using the
bundled VST matrix, metadata, and precomputed GAM contrast table.

Verified results:

- 27 GAM sample assignments
- 120,474 coefficients reproduced within 1e-10
- Maximum absolute coefficient error: 8.271161533457416e-15
- 15,175 observed genes
- 14,952 complete eight-timepoint profiles
- 223 incomplete profiles
- 12 VST genes excluded from all observed contrasts

## Reproducibility boundary

The independent reconstruction verifies coefficient values and
contrast-specific eligibility. It does not rerun historical limma
empirical-Bayes inference, moderated statistics, adjusted P-values,
or significance calls.

The copied historical scripts require their original auxiliary modules
and execution environment. They are preserved for provenance, not
advertised as standalone runnable scripts.

The original GAM generation, independent coefficient reconstruction,
and bootstrap gene-universe sensitivity are distinct procedures.
