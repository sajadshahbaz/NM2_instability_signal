#!/usr/bin/env Rscript

# R2 GAM gene-universe sensitivity validation
#
# Purpose:
# Compare the original GAM bootstrap universe (15,187 genes)
# with the observed GAM universe (15,175 genes), using identical
# biological-sample resampling draws.
#
# This script does not modify the frozen core pipeline.
# It reproduces the original bootstrap in memory and writes
# reviewer-validation outputs separately.

suppressPackageStartupMessages(library(data.table))

root <- Sys.getenv("NM2_ROOT")
if (!nzchar(root)) {
  stop("NM2_ROOT must be set")
}
root <- normalizePath(root, mustWork = TRUE)

original_script <- file.path(
  root,
  "02_methods/R/core_pipeline/06_bootstrap_instability_uncertainty.R"
)

original_lines <- readLines(original_script)
stop_line <- grep("^r500 <- run_boot\\(", original_lines)

stopifnot(length(stop_line) == 1L)

# Load original definitions, including the fixed LT reference,
# without executing the original B=500 run or its output writes.
env <- new.env(parent = globalenv())

eval(
  parse(text = paste(
    original_lines[seq_len(stop_line - 1L)],
    collapse = "\n"
  )),
  envir = env
)

observed <- fread(
  file.path(root, "04_results/tables/gam_pool_vs_strat_all.tsv"),
  select = "gene"
)

vst_genes <- rownames(env$X)
keep <- vst_genes %in% observed$gene

stopifnot(
  length(vst_genes) == 15187L,
  uniqueN(vst_genes) == 15187L,
  uniqueN(observed$gene) == 15175L,
  sum(keep) == 15175L,
  length(setdiff(observed$gene, vst_genes)) == 0L
)

# Match the original bootstrap's seeded random-number sequence.
set.seed(env$SEED)

B <- 500L
results <- vector("list", B)

for (b in seq_len(B)) {

  uv <- env$boot_subgroup("uv", c("long", "short"))
  des <- env$boot_subgroup("des", c("fast", "slow"))
  gam <- env$boot_gam()

  q25_original <- unname(quantile(
    abs(c(uv$pool, des$pool, gam$pool, env$lt$pool)),
    0.25
  ))

  q90_original <- unname(quantile(
    c(uv$inst, des$inst, gam$inst, env$lt$inst),
    0.90
  ))

  q25_restricted <- unname(quantile(
    abs(c(
      uv$pool,
      des$pool,
      gam$pool[keep],
      env$lt$pool
    )),
    0.25
  ))

  q90_restricted <- unname(quantile(
    c(
      uv$inst,
      des$inst,
      gam$inst[keep],
      env$lt$inst
    ),
    0.90
  ))

  original_fraction <- mean(
    abs(gam$pool) < q25_original &
      gam$inst >= q90_original
  )

  restricted_fraction <- mean(
    abs(gam$pool[keep]) < q25_restricted &
      gam$inst[keep] >= q90_restricted
  )

  results[[b]] <- data.table(
    replicate = b,
    original_q25 = q25_original,
    restricted_q25 = q25_restricted,
    original_q90 = q90_original,
    restricted_q90 = q90_restricted,
    original_GAM = original_fraction,
    restricted_GAM = restricted_fraction
  )
}

paired <- rbindlist(results)

saved <- fread(file.path(
  root,
  "04_results/validation/bootstrap_uncertainty/",
  "NM2_final_bootstrap_masked_fraction_B500_replicates.tsv"
))

stopifnot(
  nrow(saved) == B,
  identical(paired$replicate, saved$replicate)
)

checks <- c(
  max(abs(
    paired$original_q25 -
      saved$global_q25_abs_delta_pool
  )),
  max(abs(
    paired$original_q90 -
      saved$global_q90_instability
  )),
  max(abs(
    paired$original_GAM - saved$GAM
  ))
)

tolerance <- 1e-10

if (any(!is.finite(checks)) || any(checks >= tolerance)) {
  stop(
    "Original bootstrap reproduction failed: ",
    paste(checks, collapse = ", ")
  )
}

summarize <- function(x, label, n_genes) {
  data.table(
    universe = label,
    n_genes = n_genes,
    B = length(x),
    mean_fraction = mean(x),
    sd_fraction = sd(x),
    q2.5_fraction = unname(quantile(x, 0.025)),
    q97.5_fraction = unname(quantile(x, 0.975))
  )
}

summary <- rbindlist(list(
  summarize(paired$original_GAM, "original", 15187L),
  summarize(paired$restricted_GAM, "restricted", 15175L)
))

difference <- paired$restricted_GAM - paired$original_GAM

diagnostics <- data.table(
  maximum_original_reproduction_error = max(checks),
  mean_paired_fraction_difference = mean(difference),
  maximum_absolute_paired_fraction_difference = max(abs(difference)),
  mean_q25_difference = mean(
    paired$restricted_q25 - paired$original_q25
  ),
  maximum_absolute_q25_difference = max(abs(
    paired$restricted_q25 - paired$original_q25
  )),
  mean_q90_difference = mean(
    paired$restricted_q90 - paired$original_q90
  ),
  maximum_absolute_q90_difference = max(abs(
    paired$restricted_q90 - paired$original_q90
  ))
)

outdir <- file.path(
  root,
  "04_results/reviewer_validation/gam_gene_universe_sensitivity"
)

dir.create(outdir, recursive = TRUE, showWarnings = FALSE)

fwrite(
  paired,
  file.path(outdir, "GAM_B500_paired_replicates.tsv"),
  sep = "\t"
)

fwrite(
  summary,
  file.path(outdir, "GAM_B500_sensitivity_summary.tsv"),
  sep = "\t"
)

fwrite(
  diagnostics,
  file.path(outdir, "GAM_B500_sensitivity_diagnostics.tsv"),
  sep = "\t"
)

cat("\nOriginal bootstrap reproduction: PASS\n")
cat("Maximum error:", max(checks), "\n\n")

print(summary)
print(diagnostics)

cat("\nGAM gene-universe sensitivity: COMPLETE\n")
