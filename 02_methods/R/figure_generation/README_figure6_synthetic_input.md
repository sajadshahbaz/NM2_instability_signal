# Figure 6: historical input and regeneration

The final submission retains original Figure 6B, with Figure 6A removed.
The three historical coordinates, panel scales, colors and scenario labels
are unchanged. Only the title and axis labels are revised. The original
two-panel PDF and three-point source table remain frozen in
`01_data/precomputed/figure6/`; the design-separated R3 rendering
(`Figure6_R3_descriptive.pdf`) and its source table remain historical.

To regenerate the submitted panel only, from the repository root:

```bash
export NM2_ROOT="$PWD"
python3 02_methods/R/figure_generation/generate_figure6_minimal.py \
  --root "$PWD" --output-dir 04_results/figure6_variance_disentanglement_FINAL
```

The Python plotting port requires Matplotlib, Pillow and Poppler's pdftoppm.
Install the two Python dependencies, if absent, using
`python3 -m pip install matplotlib Pillow` in the same environment used by
the plotting command.
It independently recomputes all three median-of-medians coordinates from
the four scenario-level summaries (two designs × two noise levels) and
checks them exactly against the frozen, hash-checked aggregate table.
It regenerates only the single-panel scatterplot, without using or editing
an existing figure or rerunning the simulation. The R entry point used
by the master runner invokes this same plotting script.

The underlying historical summaries are provided in
`05_supplementary/instability_vs_variance/synthetic_benchmarks/synthetic_scenario_summary.tsv`.
The historical generator remains available in
`02_methods/R/historical_simulations/10_synthetic_instability_validation_v2_historical.R`.
See the historical simulation README for its version and prior numerical
verification. Reproduction of the underlying historical simulation is
separate from regeneration of the submitted panel.

## Scope and limitations

The historical subgroup score doubles effect divergence for opposing signs.
The variance proxy in Figure 6 is the sample variance of partition-specific
effect estimates, not the empirical VST expression-variance proxy used for
the real datasets. In the balanced two-subgroup simulation with shared
controls, P = 0, the proposed subgroup D+P score reduces to D, and the
effect-estimate variance is D²/2. The proposed score is fully determined by
that variance measure under these assumptions.

The historical three points are medians of scenario medians across designs
and noise levels, including zero-imposed-effect labels in the nonmatching
design. They are descriptive records only. Neither this aggregation nor
the separately archived design-specific display establishes that the
proposed score provides information beyond variance.
