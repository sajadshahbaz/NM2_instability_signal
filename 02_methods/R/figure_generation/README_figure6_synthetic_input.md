# Figure 6: synthetic input and reproduction

## Figure reconstruction

The plotting script:

`02_methods/R/figure_generation/figure6_variance_disentanglement.R`

reads the bundled input table:

`05_supplementary/instability_vs_variance/synthetic_benchmarks/synthetic_scenario_summary.tsv`

Set `NM2_ROOT` to the repository root before running the plotting script.

Figure 6 can therefore be reconstructed directly from the supplied
precomputed summary table. It does not require rerunning the simulation.

## Reproduction of the underlying simulation

The historical generating script is supplied at:

`02_methods/R/historical_simulations/10_synthetic_instability_validation_v2_historical.R`

It writes its generated summary to:

`04_results/synthetic_validation_v2/tables/synthetic_scenario_summary.tsv`

See `02_methods/R/historical_simulations/README.md` for the simulation
parameters, execution instructions and numerical verification.

The historical generator reproduced all 16 rows and 64 numerical summary
values of the bundled Figure 6 input table within absolute tolerance 1e-4.

## Scope and limitations

The historical simulation uses multiplicative instability formulations,
which differ from the manuscript-defined D + P formulation used for the
revised Figure 2 analysis. These procedures must not be conflated.

Figure 6 is an optional synthetic benchmark and is not executed by
`run_nm2_pipeline.R`.

Reconstruction from a supplied summary table and reproduction of the
underlying simulation are separate workflows.
