#!/usr/bin/env Rscript
# ============================================================
# run_tp.R (EXTENSION)
# Timepoint-aware DE within each block (block-aware), grouped by core condition.
# ============================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

source("modules/paths.R")
PROJECT_ROOT <- get_project_root()
MODULE_DIR   <- file.path(PROJECT_ROOT, "modules")

source(file.path(MODULE_DIR, "utils.R"))
source(file.path(MODULE_DIR, "tp.R"))

fail_if_missing <- function(var, value, must_exist=TRUE) {
  if (is.na(value) || !nzchar(value)) stop("Missing env var: ", var, call.=FALSE)
  if (must_exist && !file.exists(value)) stop("File not found for ", var, ": ", value, call.=FALSE)
  normalizePath(value, winslash="/", mustWork=FALSE)
}

ROOT_OUT  <- fail_if_missing("DTCFSF_ROOT_OUT", Sys.getenv("DTCFSF_ROOT_OUT", unset=NA), must_exist=FALSE)
VST_PATH  <- fail_if_missing("DTCFSF_VST_PATH",  Sys.getenv("DTCFSF_VST_PATH",  unset=NA), must_exist=TRUE)
META_PATH <- fail_if_missing("DTCFSF_META_PATH", Sys.getenv("DTCFSF_META_PATH", unset=NA), must_exist=TRUE)

OUT <- file.path(ROOT_OUT, "timepoint_profiles_method")
dir.create(OUT, recursive=TRUE, showWarnings=FALSE)

fdr_cut <- 0.05
min_effect <- 0.3

expr <- readr::read_tsv(VST_PATH, show_col_types=FALSE)
meta <- readr::read_csv(META_PATH, show_col_types=FALSE)

gene_col <- colnames(expr)[1]
genes <- expr[[gene_col]]
expr_mat <- as.matrix(expr[, -1])
rownames(expr_mat) <- genes

assert_required_cols(meta, c("sample_id","condition","group_type","timepoint"), "meta")

meta$sample_id  <- trimws(as.character(meta$sample_id))
meta$condition  <- tolower(trimws(as.character(meta$condition)))
meta$group_type <- tolower(trimws(as.character(meta$group_type)))
meta$timepoint  <- trimws(as.character(meta$timepoint))

common <- intersect(colnames(expr_mat), meta$sample_id)
if (!length(common)) stop("No overlapping sample_id among VST and metadata.", call.=FALSE)

expr_mat <- expr_mat[, common, drop=FALSE]
meta <- meta %>% filter(sample_id %in% common)
meta <- meta[match(colnames(expr_mat), meta$sample_id), ]
stopifnot(all(colnames(expr_mat) == meta$sample_id))

# block definition (prefer block_aware_condition)
if ("block_aware_condition" %in% colnames(meta)) {
  meta$block <- tolower(trimws(as.character(meta$block_aware_condition)))
} else if (all(c("condition","baseline_block") %in% colnames(meta))) {
  bb <- tolower(trimws(as.character(meta$baseline_block)))
  bb[is.na(bb) | bb==""] <- "pool"
  meta$block <- paste(meta$condition, bb, sep="_")
} else if ("block" %in% colnames(meta)) {
  meta$block <- tolower(trimws(as.character(meta$block)))
} else {
  meta$block <- meta$condition
}

meta$block <- as.factor(meta$block)

readr::write_csv(meta, file.path(OUT, "metadata_with_blocks_TP_method.csv"))

blocks <- levels(meta$block)

tp_list <- lapply(blocks, function(bk) {
  tp_run_block(expr_mat=expr_mat, meta=meta, block_id=bk, fdr_cut=fdr_cut, min_effect=min_effect)
})

all_tp <- dplyr::bind_rows(tp_list)
if (!nrow(all_tp)) stop("No TP results generated – check metadata/block definitions.", call.=FALSE)

readr::write_tsv(all_tp, file.path(OUT, "TP_all_tests_method.tsv"))
readr::write_tsv(all_tp %>% filter(sig), file.path(OUT, "TP_signif_tests_method.tsv"))

skips <- all_tp %>% filter(!is.na(skip_reason)) %>% distinct(block, condition, timepoint, skip_reason)
if (nrow(skips)) readr::write_tsv(skips, file.path(OUT, "TP_skipped_comparisons.tsv"))

cat("TP finished. OUT = ", OUT, "\n")

