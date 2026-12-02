#!/usr/bin/env Rscript
# =========================================================
# ARCHIVED SCRIPT (DO NOT USE FOR FINAL FIGURES)
# Reason:
# - Mixed noise levels
# - Mixed outputs
# - Not aligned with locked Figure 2 design
# - Retained only for exploratory reference
# =========================================================

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(limma)
})

nm2_root <- Sys.getenv("NM2_ROOT")
if (nm2_root == "") stop("NM2_ROOT not set")

out_dir <- file.path(nm2_root, "04_results", "synthetic_validation_v2")
fig_dir <- file.path(out_dir, "figures")
tab_dir <- file.path(out_dir, "tables")

dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tab_dir, recursive = TRUE, showWarnings = FALSE)

set.seed(123)

# =========================================================
# Locked design
# =========================================================
n_null     <- 700
n_coherent <- 100
n_opposing <- 100
n_phase    <- 100
n_genes    <- n_null + n_coherent + n_opposing + n_phase

genes <- c(
  paste0("null_", seq_len(n_null)),
  paste0("coherent_", seq_len(n_coherent)),
  paste0("opposing_", seq_len(n_opposing)),
  paste0("phase_", seq_len(n_phase))
)

truth <- data.table(
  gene = genes,
  scenario = c(
    rep("null", n_null),
    rep("coherent", n_coherent),
    rep("opposing", n_opposing),
    rep("phase", n_phase)
  )
)

n_rep <- 3
noise_levels <- c(low = 0.20, moderate = 0.50)

# Internal structures
subgroups  <- c("A", "B")
timepoints <- c("t1", "t2", "t3", "t4", "t5")

# =========================================================
# Helpers
# =========================================================
panel_flag_fraction <- function(dt) {
  # dt should contain one structure+noise panel
  x_cut <- quantile(abs(dt$delta_pool), 0.50, na.rm = TRUE)
  y_cut <- quantile(dt$instability_score, 0.90, na.rm = TRUE)

  dt[, lowpooled_highinst := abs(delta_pool) <= x_cut & instability_score >= y_cut]
  out <- dt[, .(
    frac_lowpooled_highinst = mean(lowpooled_highinst, na.rm = TRUE)
  ), by = .(scenario)]
  out
}

make_clean_summary <- function(dt) {
  out <- copy(dt)
  num_cols <- names(out)[vapply(out, is.numeric, logical(1))]
  for (cc in num_cols) out[[cc]] <- round(out[[cc]], 4)
  out
}

run_pooled_limma_subgroup <- function(expr_mat, sample_info) {
  # pooled: all treatment samples vs controls
  design <- model.matrix(~ 0 + group, data = sample_info)
  colnames(design) <- sub("^group", "", colnames(design))
  fit <- lmFit(expr_mat, design)
  cont <- makeContrasts(Treatment - Control, levels = design)
  fit2 <- eBayes(contrasts.fit(fit, cont))
  tt <- topTable(fit2, number = Inf, sort.by = "none")
  data.table(gene = rownames(tt), pooled_logFC = tt$logFC, pooled_P = tt$P.Value, pooled_adjP = tt$adj.P.Val)
}

run_stratified_limma_subgroup <- function(expr_mat, sample_info) {
  # A vs control, B vs control
  design <- model.matrix(~ 0 + label, data = sample_info)
  colnames(design) <- sub("^label", "", colnames(design))
  fit <- lmFit(expr_mat, design)

  cont <- makeContrasts(
    A_vs_C = A - Control,
    B_vs_C = B - Control,
    levels = design
  )
  fit2 <- eBayes(contrasts.fit(fit, cont))

  ttA <- topTable(fit2, coef = "A_vs_C", number = Inf, sort.by = "none")
  ttB <- topTable(fit2, coef = "B_vs_C", number = Inf, sort.by = "none")

  data.table(
    gene = rownames(ttA),
    delta_1 = ttA$logFC,
    delta_2 = ttB$logFC
  )
}

run_pooled_limma_timecourse <- function(expr_mat, sample_info) {
  # pooled: all timepoints vs control
  design <- model.matrix(~ 0 + group, data = sample_info)
  colnames(design) <- sub("^group", "", colnames(design))
  fit <- lmFit(expr_mat, design)
  cont <- makeContrasts(Treatment - Control, levels = design)
  fit2 <- eBayes(contrasts.fit(fit, cont))
  tt <- topTable(fit2, number = Inf, sort.by = "none")
  data.table(gene = rownames(tt), pooled_logFC = tt$logFC, pooled_P = tt$P.Value, pooled_adjP = tt$adj.P.Val)
}

run_timeaware_limma_timecourse <- function(expr_mat, sample_info) {
  design <- model.matrix(~ 0 + label, data = sample_info)
  colnames(design) <- sub("^label", "", colnames(design))
  fit <- lmFit(expr_mat, design)

  cont <- makeContrasts(
    t1_vs_C = t1 - Control,
    t2_vs_C = t2 - Control,
    t3_vs_C = t3 - Control,
    t4_vs_C = t4 - Control,
    t5_vs_C = t5 - Control,
    levels = design
  )
  fit2 <- eBayes(contrasts.fit(fit, cont))

  out_list <- list()
  coef_names <- c("t1_vs_C", "t2_vs_C", "t3_vs_C", "t4_vs_C", "t5_vs_C")
  tp_names   <- c("t1", "t2", "t3", "t4", "t5")

  for (i in seq_along(coef_names)) {
    tt <- topTable(fit2, coef = coef_names[i], number = Inf, sort.by = "none")
    out_list[[i]] <- data.table(
      gene = rownames(tt),
      timepoint = tp_names[i],
      logFC = tt$logFC,
      P = tt$P.Value,
      adjP = tt$adj.P.Val
    )
  }

  rbindlist(out_list)
}

# =========================================================
# Synthetic generators
# =========================================================
simulate_subgroup_dataset <- function(noise_sd, noise_name) {
  # controls
  control_cols <- paste0("C", seq_len(n_rep))
  A_cols <- paste0("A", seq_len(n_rep))
  B_cols <- paste0("B", seq_len(n_rep))
  all_cols <- c(control_cols, A_cols, B_cols)

  expr <- matrix(NA_real_, nrow = n_genes, ncol = length(all_cols),
                 dimnames = list(genes, all_cols))

  # baseline control centered near 0
  expr[, control_cols] <- replicate(n_rep, rnorm(n_genes, 0, noise_sd))

  idx_null     <- truth$scenario == "null"
  idx_coherent <- truth$scenario == "coherent"
  idx_opposing <- truth$scenario == "opposing"
  idx_phase    <- truth$scenario == "phase"

  # A subgroup
  A_mean <- numeric(n_genes)
  A_mean[idx_null]     <- 0
  A_mean[idx_coherent] <- 1.0
  A_mean[idx_opposing] <- 1.5
  A_mean[idx_phase]    <- 0

  # B subgroup
  B_mean <- numeric(n_genes)
  B_mean[idx_null]     <- 0
  B_mean[idx_coherent] <- 1.2
  B_mean[idx_opposing] <- -1.5
  B_mean[idx_phase]    <- 0

  expr[, A_cols] <- replicate(n_rep, rnorm(n_genes, A_mean, noise_sd))
  expr[, B_cols] <- replicate(n_rep, rnorm(n_genes, B_mean, noise_sd))

  sample_info <- data.table(
    sample = all_cols,
    group = c(rep("Control", n_rep), rep("Treatment", 2 * n_rep)),
    label = c(rep("Control", n_rep), rep("A", n_rep), rep("B", n_rep)),
    structure = "subgroup",
    noise = noise_name
  )

  list(expr = expr, sample_info = sample_info)
}

simulate_timecourse_dataset <- function(noise_sd, noise_name) {
  control_cols <- paste0("C", seq_len(n_rep))
  tp_cols <- unlist(lapply(timepoints, function(tp) paste0(tp, "_", seq_len(n_rep))))
  all_cols <- c(control_cols, tp_cols)

  expr <- matrix(NA_real_, nrow = n_genes, ncol = length(all_cols),
                 dimnames = list(genes, all_cols))

  expr[, control_cols] <- replicate(n_rep, rnorm(n_genes, 0, noise_sd))

  idx_null     <- truth$scenario == "null"
  idx_coherent <- truth$scenario == "coherent"
  idx_opposing <- truth$scenario == "opposing"
  idx_phase    <- truth$scenario == "phase"

  phase_means <- c(t1 = 1.2, t2 = 0.8, t3 = 0.0, t4 = -0.8, t5 = -1.1)

  for (tp in timepoints) {
    cols <- paste0(tp, "_", seq_len(n_rep))
    tp_mean <- numeric(n_genes)

    tp_mean[idx_null]     <- 0
    tp_mean[idx_coherent] <- 1.0
    tp_mean[idx_opposing] <- 0
    tp_mean[idx_phase]    <- phase_means[[tp]]

    expr[, cols] <- replicate(n_rep, rnorm(n_genes, tp_mean, noise_sd))
  }

  sample_info <- data.table(
    sample = all_cols,
    group = c(rep("Control", n_rep), rep("Treatment", length(tp_cols))),
    label = c(rep("Control", n_rep), rep(rep(timepoints, each = n_rep), times = 1)),
    structure = "timecourse",
    noise = noise_name
  )

  list(expr = expr, sample_info = sample_info)
}

# =========================================================
# Run synthetic datasets
# =========================================================
all_subgroup_rows <- list()
all_time_rows <- list()
all_limma_rows <- list()

for (nm in names(noise_levels)) {
  noise_sd <- noise_levels[[nm]]

  # ---------------- subgroup ----------------
  sg <- simulate_subgroup_dataset(noise_sd, nm)
  pooled_sg <- run_pooled_limma_subgroup(sg$expr, sg$sample_info)
  strat_sg  <- run_stratified_limma_subgroup(sg$expr, sg$sample_info)

  sg_sum <- merge(pooled_sg, strat_sg, by = "gene")
  sg_sum <- merge(sg_sum, truth, by.x = "gene", by.y = "gene")

  sg_sum[, `:=`(
    noise = nm,
    structure = "subgroup",
    delta_pool = pooled_logFC,
    hetero_gap = abs(delta_1 - delta_2),
    discordance = fifelse(sign(delta_1) != sign(delta_2) & delta_1 != 0 & delta_2 != 0, 1, 0),
    instability_score = abs(delta_1 - delta_2) * (1 + fifelse(sign(delta_1) != sign(delta_2) & delta_1 != 0 & delta_2 != 0, 1, 0)),
    var_proxy = ((delta_1 - mean(c(delta_1, delta_2)))^2 + (delta_2 - mean(c(delta_1, delta_2)))^2) / 1
  ), by = gene]

  all_subgroup_rows[[nm]] <- copy(sg_sum)

  # limma scenario summary for subgroup
  limma_sg_summary <- sg_sum[, .(
    pooled_abs_logFC = median(abs(pooled_logFC), na.rm = TRUE),
    stratified_abs_logFC = median((abs(delta_1) + abs(delta_2)) / 2, na.rm = TRUE),
    pooled_sig_rate = mean(pooled_adjP < 0.05, na.rm = TRUE)
  ), by = .(noise, structure, scenario)]

  all_limma_rows[[paste0("sg_", nm)]] <- limma_sg_summary

  # ---------------- timecourse ----------------
  tc <- simulate_timecourse_dataset(noise_sd, nm)
  pooled_tc <- run_pooled_limma_timecourse(tc$expr, tc$sample_info)
  aware_tc  <- run_timeaware_limma_timecourse(tc$expr, tc$sample_info)

  aware_wide <- dcast(aware_tc, gene ~ timepoint, value.var = "logFC")
  tc_sum <- merge(pooled_tc, aware_wide, by = "gene")
  tc_sum <- merge(tc_sum, truth, by = "gene")

  tp_cols <- timepoints

  tc_sum[, noise := nm]
  tc_sum[, structure := "timecourse"]
  tc_sum[, delta_pool := pooled_logFC]
  tc_sum[, hetero_gap := apply(.SD, 1, function(x) max(x) - min(x)), .SDcols = tp_cols]
  tc_sum[, discordance := apply(.SD, 1, function(x) {
    sp <- sign(mean(x))
    mean(sign(x) != sp)
  }), .SDcols = tp_cols]
  tc_sum[, instability_score := apply(.SD, 1, function(x) {
    gap <- max(x) - min(x)
    disc <- mean(sign(x) != sign(mean(x)))
    abs(gap) * (1 + disc)
  }), .SDcols = tp_cols]
  tc_sum[, var_proxy := apply(.SD, 1, var), .SDcols = tp_cols]

  all_time_rows[[nm]] <- copy(tc_sum)

  limma_tc_summary <- tc_sum[, .(
    pooled_abs_logFC = median(abs(pooled_logFC), na.rm = TRUE),
    timeaware_abs_logFC = median(rowMeans(abs(as.matrix(.SD))), na.rm = TRUE)
  ), .SDcols = tp_cols, by = .(noise, structure, scenario)]

  all_limma_rows[[paste0("tc_", nm)]] <- limma_tc_summary
}

subgroup_summary <- rbindlist(all_subgroup_rows, use.names = TRUE, fill = TRUE)
timecourse_summary <- rbindlist(all_time_rows, use.names = TRUE, fill = TRUE)
combined <- rbindlist(list(
  subgroup_summary[, .(gene, noise, structure, scenario, delta_pool, hetero_gap, discordance, instability_score, var_proxy)],
  timecourse_summary[, .(gene, noise, structure, scenario, delta_pool, hetero_gap, discordance, instability_score, var_proxy)]
), use.names = TRUE)

# =========================================================
# Scenario summaries with panel-level thresholds
# =========================================================
panel_summary_list <- list()
for (nm in names(noise_levels)) {
  for (st in c("subgroup", "timecourse")) {
    panel_dt <- combined[noise == nm & structure == st]
    pf <- panel_flag_fraction(copy(panel_dt))
    pf[, `:=`(noise = nm, structure = st)]
    panel_summary_list[[paste(nm, st, sep = "_")]] <- pf
  }
}
panel_flags <- rbindlist(panel_summary_list, use.names = TRUE)

scenario_summary <- combined[, .(
  median_abs_delta_pool = median(abs(delta_pool), na.rm = TRUE),
  median_instability = median(instability_score, na.rm = TRUE),
  median_var_proxy = median(var_proxy, na.rm = TRUE)
), by = .(noise, structure, scenario)]

scenario_summary <- merge(
  scenario_summary,
  panel_flags,
  by = c("noise", "structure", "scenario"),
  all.x = TRUE
)

scenario_summary <- make_clean_summary(scenario_summary)

# Limma summary
limma_summary <- rbindlist(all_limma_rows, use.names = TRUE, fill = TRUE)
limma_summary <- make_clean_summary(limma_summary)

# Clean tables
truth_clean <- make_clean_summary(truth)
subgroup_clean <- make_clean_summary(subgroup_summary)
timecourse_clean <- make_clean_summary(timecourse_summary)
combined_clean <- make_clean_summary(combined)

fwrite(truth_clean, file.path(tab_dir, "synthetic_truth.tsv"), sep = "\t")
fwrite(subgroup_clean, file.path(tab_dir, "synthetic_subgroup_summary.tsv"), sep = "\t")
fwrite(timecourse_clean, file.path(tab_dir, "synthetic_timecourse_summary.tsv"), sep = "\t")
fwrite(combined_clean, file.path(tab_dir, "synthetic_combined_summary.tsv"), sep = "\t")
fwrite(scenario_summary, file.path(tab_dir, "synthetic_scenario_summary.tsv"), sep = "\t")
fwrite(limma_summary, file.path(tab_dir, "synthetic_limma_summary.tsv"), sep = "\t")

# =========================================================
# Figures
# =========================================================

# 1 pooled effect vs instability
p1 <- ggplot(combined, aes(x = abs(delta_pool), y = instability_score, color = scenario)) +
  geom_point(alpha = 0.25, size = 0.8) +
  facet_grid(noise ~ structure) +
  theme_bw(base_size = 12) +
  labs(
    title = "Synthetic validation: pooled effect vs instability",
    x = "|pooled effect|",
    y = "instability score"
  )

ggsave(file.path(fig_dir, "synthetic_pooled_vs_instability.png"), p1, width = 10, height = 7, dpi = 300)

# 2 instability vs variance
p2 <- ggplot(combined, aes(x = var_proxy, y = instability_score, color = scenario)) +
  geom_point(alpha = 0.25, size = 0.8) +
  facet_grid(noise ~ structure) +
  theme_bw(base_size = 12) +
  labs(
    title = "Synthetic validation: instability vs variance",
    x = "variance proxy",
    y = "instability score"
  )

ggsave(file.path(fig_dir, "synthetic_instability_vs_variance.png"), p2, width = 10, height = 7, dpi = 300)

# 3 median instability by scenario
p3 <- ggplot(scenario_summary, aes(x = scenario, y = median_instability, fill = scenario)) +
  geom_col() +
  facet_grid(noise ~ structure) +
  theme_bw(base_size = 12) +
  labs(
    title = "Synthetic validation: median instability by scenario",
    x = NULL,
    y = "median instability"
  )

ggsave(file.path(fig_dir, "synthetic_median_instability_by_scenario.png"), p3, width = 10, height = 7, dpi = 300)

# 4 low pooled / high instability fraction
p4 <- ggplot(scenario_summary, aes(x = scenario, y = frac_lowpooled_highinst, fill = scenario)) +
  geom_col() +
  facet_grid(noise ~ structure) +
  theme_bw(base_size = 12) +
  labs(
    title = "Synthetic validation: low pooled / high instability fraction",
    x = NULL,
    y = "fraction"
  )

ggsave(file.path(fig_dir, "synthetic_lowpooled_highinst_fraction.png"), p4, width = 10, height = 7, dpi = 300)

# 5 limma comparison
limma_long <- melt(
  limma_summary,
  id.vars = c("noise", "structure", "scenario"),
  measure.vars = c("pooled_abs_logFC", "stratified_abs_logFC", "timeaware_abs_logFC", "pooled_sig_rate"),
  variable.name = "metric",
  value.name = "value",
  variable.factor = FALSE
)

limma_long <- limma_long[!is.na(value)]

p5 <- ggplot(limma_long, aes(x = scenario, y = value, fill = metric)) +
  geom_col(position = "dodge") +
  facet_grid(noise ~ structure, scales = "free_y") +
  theme_bw(base_size = 12) +
  labs(
    title = "Synthetic validation: pooled vs stratified/time-aware limma",
    x = NULL,
    y = "value"
  )

ggsave(file.path(fig_dir, "synthetic_limma_comparison.png"), p5, width = 12, height = 8, dpi = 300)

cat("Synthetic validation V2 completed.\n")
