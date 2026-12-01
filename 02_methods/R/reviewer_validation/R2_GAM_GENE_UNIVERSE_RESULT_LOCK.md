# R2 GAM gene-universe provenance and sensitivity result lock

## Status

SCIENTIFIC VALIDATION PASS / ADMINISTRATIVELY OPEN

The original GAM analysis and bootstrap outputs remain unchanged.

Administrative closure requires manuscript updates, reviewer-response text,
revision highlighting, exact line references, and revision-ledger updates.

## 1. Observed GAM contrast provenance

Historical contrast-generation code:
`nature_method_final/old_files/PROJECT_PRIVATE/WORKSPACE_FULL_SNAPSHOT/modules/tp.R`

Historical runner:
`nature_method_final/old_files/PROJECT_PRIVATE/WORKSPACE_FULL_SNAPSHOT/run_tp.R`

Historical contrast table:
`/home/saji/dtcfsf_test_run/timepoint_profiles_method/TP_all_tests_method.tsv`

The historical generator used limma to estimate each treatment-timepoint
contrast against the corresponding control samples.

Before fitting each contrast, genes were retained when their variance
across the selected samples was finite and strictly positive.

This eligibility rule was applied separately for each contrast.

The significance flag was assigned after contrast estimation and was
not used to filter retained contrast rows.

Independent reconstruction of the positive-variance eligibility rule
reproduced the exact retained gene set at all eight GAM timepoints.

## 2. Observed GAM gene universe

Full VST matrix:
15,187 genes.

Observed GAM contrast union:
15,175 genes.

Difference:
12 genes present in VST but absent from every observed GAM contrast.

All 12 excluded genes had zero variance across the GAM samples.

Observed GAM profile completeness:

- Eight timepoints: 14,952 genes.
- Fewer than eight timepoints: 223 genes.
- Total observed GAM genes: 15,175.

The observed GAM instability pipeline did not impose an eight-timepoint
completeness requirement.

## 3. Figure 4 observed masking

The Figure 4 cross-condition panel uses global thresholds calculated
across UV, DES, GAM, and LT.

Observed GAM:

- Genes: 15,175.
- Masked genes: 512.
- Masked fraction: 0.03373970.

All 512 masked GAM genes have complete eight-timepoint profiles.

Restricting the observed GAM denominator to complete profiles gives:

- Complete genes: 14,952.
- Masked genes: 512.
- Masked fraction: 0.03424291.

This is a completeness sensitivity result, not a replacement for the
original Figure 4 estimate.

## 4. Bootstrap gene-universe sensitivity

Executable script:
`02_methods/R/reviewer_validation/04_gam_gene_universe_sensitivity.R`

The original bootstrap was reproduced using its original functions,
random seed, LT reference, and resampling sequence.

The sensitivity comparison used the same 500 resampling draws for
both gene universes.

Original universe:
15,187 GAM genes.

Restricted universe:
15,175 observed GAM genes.

UV, DES, and LT remained unchanged.

Global thresholds were recalculated separately for each universe.

### Original bootstrap

- Mean masked fraction: 0.03514664.
- SD: 0.006816116.
- 2.5th percentile: 0.02287647.
- 97.5th percentile: 0.04800816.

### Restricted bootstrap

- Mean masked fraction: 0.03519012.
- SD: 0.006826762.
- 2.5th percentile: 0.02286326.
- 97.5th percentile: 0.04811532.

### Paired diagnostics

- Maximum original-bootstrap reproduction error: 5.107026e-15.
- Mean paired masked-fraction difference: 4.347675e-05.
- Maximum absolute paired difference: 0.0003652391.
- Mean global Q25 difference: 6.389933e-05.
- Maximum absolute global Q25 difference: 0.000133409.
- Mean global Q90 difference: 9.632005e-05.
- Maximum absolute global Q90 difference: 0.0004872874.

## 5. Locked interpretation

The difference between 15,175 observed GAM genes and 15,187
bootstrap genes originates from contrast-specific variance eligibility
in the historical observed contrast-generation workflow.

The matched 500-replicate sensitivity analysis demonstrates that
restricting the bootstrap to the observed GAM gene universe has
negligible numerical influence on the GAM masked-fraction uncertainty.

The original Figure 4 bootstrap SD can be retained.

The original GAM results and core pipeline must not be silently changed.

## 6. Limitations

The bootstrap estimates time-course effects directly from resampled
biological samples in the full VST matrix.

It does not rerun limma contrast estimation or apply the historical
contrast-specific positive-variance eligibility rule within each
bootstrap replicate.

The restricted-universe sensitivity test removes the 12 genes absent
from the observed GAM contrast union. It does not reconstruct
contrast-specific eligibility separately within each bootstrap replicate.

The observed GAM analysis includes 223 genes with incomplete
timepoint profiles.

The absence of incomplete profiles among the 512 observed masked
genes does not establish that missing timepoints have no effect on
all GAM instability rankings.

## 7. Permitted claims

- The observed GAM contrast union contains 15,175 genes.
- The bootstrap uses the full 15,187-gene VST universe.
- Historical contrast-specific positive-variance filtering explains
  the difference.
- The historical retained gene sets were independently reproduced
  at all eight timepoints.
- All 512 observed Figure 4 masked GAM genes have eight timepoints.
- Matched B=500 gene-universe sensitivity produced negligible changes
  in GAM bootstrap uncertainty.
- The original Figure 4 GAM uncertainty estimate was retained.

## 8. Prohibited claims

Do NOT claim:

- that all observed GAM genes have eight timepoints;
- that the 223 incomplete profiles were removed from the original analysis;
- that all 15,187 bootstrap genes passed historical contrast eligibility;
- that bootstrap resampling reruns historical limma contrasts;
- that the sensitivity analysis reconstructs contrast-specific
  eligibility within every bootstrap replicate;
- that missingness cannot affect other GAM rankings;
- that the GAM instability definition is identical to the UV/DES
  subgroup instability definition;
- that the reviewer objection is administratively closed.

## 9. SHA256 provenance

Validation script:
`54a82c0d2f451be81bb3479aedc9337a2acc0cd9cee1e2730747fa0af9119572`

Paired B500 replicates:
`e8c30a230ddb000f13068996d0b75b547b8e6d0ece7942f419c939c8ecf3dd2e`

Sensitivity summary:
`d95fa73c1e47ab06ec1a05e389d453f8fbde33e6919866495fb273a7abb3dead`

Sensitivity diagnostics:
`5a7aac3a4c1530cb84be45fc3cd0bc02fcc9af976c96ecda7f46d2658e9605f4`

## 10. Administrative status

Scientific validation: PASS.

Original bootstrap reproduction: PASS.

Gene-universe sensitivity: PASS.

Protected core files: UNCHANGED.

Manuscript clarification: PENDING.

Reviewer-response text: PENDING.

Exact revised line references: PENDING.

Revision highlighting and ledger: PENDING.

Reviewer objection: ADMINISTRATIVELY OPEN.
