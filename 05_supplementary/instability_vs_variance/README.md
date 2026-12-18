# Instability and variance: descriptive supporting materials

This directory preserves the historical analyses comparing instability
scores with variance measures. It does not establish that the proposed
instability score is independent of variance or adds information beyond
variance. The manuscript withdraws that interpretation.

## Real data

The tables under `regression_outputs/` record historical exploratory
comparisons using the VST expression-variance proxy. Masking status is
defined partly by instability; analyses of that status must not be
interpreted as independent validation of the instability score.

## Synthetic data and Figure 6

`synthetic_benchmarks/synthetic_scenario_summary.tsv` contains the historical
scenario summaries by simulation design and noise. The historical subgroup
score was effect divergence with an additional factor of two for opposing
signs. The historical variance proxy is the sample variance of estimated
subgroup or timepoint effects. With balanced subgroups and shared controls,
P = 0 and D+P = D; subgroup-effect variance is D²/2. The proposed score is
therefore determined by that variance measure under these assumptions.

The original three plotted coordinates in `raw_tables/figure6_source_table.tsv`
are medians of four scenario medians across two designs and two noise levels.
Opposing effects were imposed only in subgroup simulations, and phase
effects only in time-course simulations; the corresponding labels had zero
imposed effect in the other design. These points are historical descriptive
summaries, not a common-scale benchmark of the proposed D+P score.

The PDF under `figures/` is the original historical two-panel version,
preserved for provenance. The submitted Figure 6 is the single-panel,
descriptively relabelled plot regenerated from the original panel B summaries:
`04_results/figure6_variance_disentanglement_FINAL/Figure6_R3_minimal.pdf`.
See the Figure 6 regeneration README for provenance and reproduction.

No source tables or historical analyses were deleted or recalculated.
