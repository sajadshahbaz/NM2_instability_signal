# Reviewer-Driven Validation

## Scope

This directory contains revision-specific validation analyses added in response to reviewer concerns.

These analyses are deliberately separated from the core manuscript runner. They test robustness and interpretation without silently changing the locked instability definition or the original core analysis workflow.

Outputs are stored under:

```text
04_results/reviewer_validation/
```

## Reproduction Commands and Environment Scope

Run from the repository root with the required R/Python packages installed:

```bash
export NM2_ROOT="$PWD"
Rscript 02_methods/R/reviewer_validation/01_formal_interaction_validation.R
Rscript 02_methods/R/reviewer_validation/02_independent_enrichment_validation.R
Rscript 02_methods/R/reviewer_validation/03_subgroup_sample_size_sensitivity.R
Rscript 02_methods/R/reviewer_validation/04_gam_gene_universe_sensitivity.R
python3 02_methods/R/reviewer_validation/05_gam_contrast_reconstruction.py
```

Run 01 before 02 because enrichment consumes formal-interaction outputs. R dependencies include data.table and limma; Python requires numpy and pandas. Script 03 also requires sha256sum and NM2_ROOT; script 04 requires NM2_ROOT.

These commands reproduce supplied revision-specific validations, not the entire historical analysis environment. The GAM Python script reconstructs contrast eligibility and coefficients, not historical limma empirical-Bayes inference or adjusted P-values. Historical GAM provenance and Figure 6 simulation procedures are documented separately under historical_gam_provenance/README.md and historical_simulations/README.md. Historical software versions must not be conflated with the current reconstruction environment.

### Corrected Figure 2 synthetic validation

From the repository root, with `NM2_ROOT` set as above:

```bash
Rscript 02_methods/R/figure_generation/figure2_instability_enrichment.R
```

Requires R packages `data.table`, `ggplot2`, and `limma`. The script uses random seed 123, 100 simulation iterations, and writes results under `04_results/figure2c/`. This is the corrected Figure 2 analysis and must be distinguished from the historical Figure 6 simulation generator.

## Formal Interaction Validation

Script:

```text
01_formal_interaction_validation.R
```

This analysis evaluates formal interaction structure relevant to the interpretation of pooled versus subgroup-aware effects.

## Independent Enrichment Validation

Script:

```text
02_independent_enrichment_validation.R
```

This analysis provides an independent enrichment-oriented validation of instability-prioritized signal structure.

## Subgroup and Sample-Size Sensitivity

Script:

```text
03_subgroup_sample_size_sensitivity.R
```

The finalized sensitivity analysis contains two complementary perturbation designs.

### UV: Leave-One-Treatment-Timepoint-Out

Fourteen leave-one-treatment-timepoint-out perturbations were evaluated.

Across perturbations:

- Spearman correlation with the full-data instability ranking: median 0.9837, range 0.9614-0.9919.
- Top-set Jaccard similarity: median 0.8759, range 0.7966-0.9167.
- Retention of the original top set: median 0.9338, range 0.8868-0.9566.
- Full-data median instability: 0.4278.
- Perturbed median instability: median 0.4244, range 0.4041-0.4683.

These results show that the UV instability ranking and high-instability set are highly stable to removal of individual treatment-timepoint observations.

### DES: Exhaustive n=3 to n=2 Per-Cell Sensitivity

Eighty-one exhaustive reduced-sample configurations were evaluated by reducing each DES cell from three to two samples.

Across perturbations:

- Spearman correlation with the full-data instability ranking: median 0.7536, range 0.6138-0.8444.
- Top-set Jaccard similarity: median 0.5320, range 0.3885-0.6812.
- Retention of the original top set: median 0.6945, range 0.5596-0.8104.
- Full-data median instability: 0.3919.
- Perturbed median instability: median 0.4124, range 0.3306-0.5442.

DES is therefore less stable than UV under deliberate sample-size reduction, as expected for the smaller subgroup design, but retains substantial rank and top-set structure across the exhaustive perturbations.

The sensitivity results should not be interpreted as demonstrating invariance to sample size. Instead, they quantify the degree to which the observed instability structure persists under the specific perturbations tested.

## Design and Result Locks

The analysis design and finalized interpretation are documented in:

```text
R2C2_R3C1_DESIGN_LOCK.md
R2C2_R3C1_RESULT_LOCK.md
```

These lock files should be consulted together with the generated TSV outputs when auditing reviewer-response claims.

## Historical Bootstrap Audit

Historical bootstrap reconstruction material is retained under:

```text
historical_bootstrap_audit/
```

This material is provenance/audit support and is not part of the current master manuscript runner.

## GAM Contrast Reconstruction and Gene-Universe Sensitivity

These reviewer-specific validations establish the provenance of the GAM
time-course coefficients and test the effect of the observed-versus-bootstrap
gene-universe discrepancy. They do not modify the frozen core analysis.

### Independent GAM contrast reconstruction

Run from the repository root:

    python 02_methods/R/reviewer_validation/05_gam_contrast_reconstruction.py

Repository inputs:

- `01_data/processed/vst_counts_filtered.tsv`
- `01_data/metadata/Simplified_Metadata_Table.core.csv`
- `01_data/precomputed/gamma/gamma_timepoint_effects.tsv`

The repository uses condition `gam` and block `gam_pool`; the historical
contrast table uses condition `gamma`. All 27 GAM sample assignments
were independently verified against historical metadata.

The reconstruction uses three 00h controls and three treatment samples
at each of eight timepoints. It applies the historical contrast-specific
finite, positive-variance eligibility rule and computes treatment-minus-control
coefficients.

Validation results:

- All 120,474 frozen GAM coefficients reproduced within 1e-10.
- Maximum absolute coefficient error: 8.271161533457416e-15.
- Observed GAM genes: 15,175.
- Complete eight-timepoint profiles: 14,952.
- Incomplete profiles: 223.
- Twelve VST genes absent from all observed GAM contrasts.

This independent reconstruction validates gene eligibility and coefficients.
It does not rerun limma empirical-Bayes inference or reproduce moderated
statistics and adjusted P-values.

### GAM gene-universe sensitivity

Run from the repository root:

    Rscript 02_methods/R/reviewer_validation/04_gam_gene_universe_sensitivity.R

Outputs:

    04_results/reviewer_validation/gam_gene_universe_sensitivity/

The paired B=500 analysis compares the original 15,187-gene GAM bootstrap
universe against the 15,175-gene observed GAM universe using identical
biological-sample resampling draws.

Original bootstrap mean masked fraction: 0.03514664; SD: 0.006816116.
Restricted bootstrap mean masked fraction: 0.03519012; SD: 0.006826762.
Mean paired fraction difference: 4.347675e-05.

The original bootstrap was reproduced with maximum numerical error
5.107026e-15. The original Figure 4 uncertainty estimate is retained.

The bootstrap does not rerun historical limma contrasts or reproduce
contrast-specific eligibility separately within each replicate.

### Scientific result lock

See `R2_GAM_GENE_UNIVERSE_RESULT_LOCK.md` for the detailed provenance,
limitations, permitted claims, prohibited claims, and SHA256 checksums.

Scientific validation: PASS.
Manuscript integration and reviewer-response documentation: PENDING.
