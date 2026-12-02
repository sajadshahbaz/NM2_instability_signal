# Historical synthetic benchmark underlying Figure 6

## Scope

This directory preserves the historical simulation generator:

`10_synthetic_instability_validation_v2_historical.R`

It reproduces the synthetic scenario summary bundled at:

`05_supplementary/instability_vs_variance/synthetic_benchmarks/synthetic_scenario_summary.tsv`

The summary is an input to:

`02_methods/R/figure_generation/figure6_variance_disentanglement.R`

The historical generator is supplied for provenance and reproduction of the
Figure 6 benchmark. It is not the revised Figure 2 simulation procedure.

## Simulation design

- Random seed: 123
- Genes: 1,000 (700 null; 100 coherent; 100 opposing; 100 phase)
- Structures: subgroup and timecourse
- Noise standard deviations: 0.20 and 0.50
- Biological replicates: 3 per simulated group or timepoint
- Subgroups: A and B
- Timepoints: t1 through t5
- Differential expression framework: limma

The subgroup simulation assigns opposing effects of +1.5 and -1.5.
The timecourse phase pattern is +1.2, +0.8, 0, -0.8, -1.1.

## Historical scoring

The subgroup generator uses:

    abs(delta_1 - delta_2) * (1 + sign_flip)

The timecourse generator uses the range of timepoint effects multiplied
by one plus its discordance fraction.

These historical multiplicative formulations must not be described as
equivalent to the manuscript-defined D + P score used in the revised
Figure 2 analysis.

## Reproduce the historical summary

From the repository root:

    TMPROOT="$(mktemp -d)"
    NM2_ROOT="$TMPROOT" Rscript \
      02_methods/R/historical_simulations/10_synthetic_instability_validation_v2_historical.R

Generated table:

    $TMPROOT/04_results/synthetic_validation_v2/tables/synthetic_scenario_summary.tsv

Compare it with:

    05_supplementary/instability_vs_variance/synthetic_benchmarks/synthetic_scenario_summary.tsv

The historical generator also produces five other supplementary synthetic
tables and exploratory plots.

## Verification

An isolated execution of the historical generator reproduced all 16 rows
and all 64 numerical summary values in the bundled Figure 6 input table,
with zero mismatches at absolute tolerance 1e-4.

This establishes numerical reproduction of the historical summary, not
equivalence between historical and revised instability formulations.

## Figure reconstruction

The Figure 6 plotting script consumes the bundled supplementary summary
table. Reconstruction of Figure 6 from that precomputed table is distinct
from rerunning the historical synthetic simulation.
