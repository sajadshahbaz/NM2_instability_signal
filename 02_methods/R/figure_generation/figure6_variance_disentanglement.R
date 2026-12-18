#!/usr/bin/env Rscript
# R3 submission: preserve original historical Figure 6B, remove redundant A,
# and correct interpretation. No simulations or new statistical analysis.
root <- Sys.getenv("NM2_ROOT")
if (root == "") stop("NM2_ROOT not set")
script <- file.path(root, "02_methods/R/figure_generation/generate_figure6_minimal.py")
output <- file.path(root, "04_results/figure6_variance_disentanglement_FINAL")
status <- system2("python3", c(shQuote(script), "--root", shQuote(root),
                                  "--output-dir", shQuote(output)))
if (status != 0L) stop("Figure 6 minimal regeneration failed")
