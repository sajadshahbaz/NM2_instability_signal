#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(cowplot)
})

nm2_root <- Sys.getenv("NM2_ROOT")
if (nm2_root == "") stop("NM2_ROOT not set")

in_file <- file.path(
  nm2_root,
  "05_supplementary", "instability_vs_variance",
  "synthetic_benchmarks", "synthetic_scenario_summary.tsv"
)

out_dir <- file.path(nm2_root, "04_results", "figure6_variance_disentanglement_FINAL")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

if (!file.exists(in_file)) stop("Missing input: ", in_file)

dt <- fread(in_file)
setnames(dt, tolower(names(dt)))

required <- c("scenario", "median_instability", "median_var_proxy", "median_abs_delta_pool")
missing <- setdiff(required, names(dt))
if (length(missing) > 0) {
  stop("Missing columns: ", paste(missing, collapse = ", "))
}


# R3: descriptive visualization of historical simulation summaries.
# Preserve structure and noise; do not aggregate across designs.
dt_main <- copy(dt)[
  scenario %in% c("coherent", "opposing", "phase")
]
dt_main[, scenario := factor(
  scenario, levels = c("coherent", "opposing", "phase")
)]
dt_main[, structure := factor(
  structure, levels = c("subgroup", "timecourse"),
  labels = c("Subgroup", "Time-course")
)]

final_plot <- ggplot(
  dt_main,
  aes(
    x = median_var_proxy,
    y = median_instability,
    color = scenario,
    shape = noise
  )
) +
  geom_point(size = 3) +
  facet_wrap(~structure, scales = "free") +
  theme_minimal(base_size = 12) +
  theme(panel.grid.minor = element_blank()) +
  labs(
    title = "Historical instability and variance proxy across synthetic designs",
    x = "Median variance proxy",
    y = "Median historical instability score",
    color = "Scenario",
    shape = "Noise"
  )

ggsave(
  file.path(out_dir, "Figure6_R3_descriptive.pdf"),
  final_plot, width = 9, height = 4.5
)

fwrite(
  dt_main,
  file.path(out_dir, "figure6_R3_source_table.tsv"),
  sep = "\t"
)

cat("Figure 6 FINAL generated:\n", out_dir, "\n\n")
print(dt_main)
