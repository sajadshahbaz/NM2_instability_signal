# ============================================================
# Module: tp.R
# Part of: DTC-FSF_v1.0.0
#
# NOTE:
#   This module is NOT part of the locked DTC-FSF publication core.
#   Keep it as an auxiliary timepoint-DE utility and do NOT wire it
#   into benchmark adapters labeled "DTC-FSF".
# ============================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(limma)
  library(tibble)
})

tp_empty_result <- function(block_id, condition, reason, timepoint = NA_character_) {
  tibble(
    gene             = character(0),
    block            = as.character(block_id),
    condition        = as.character(condition),
    timepoint        = as.character(timepoint),
    contrast_id      = character(0),
    logFC            = numeric(0),
    AveExpr          = numeric(0),
    t                = numeric(0),
    P.Value          = numeric(0),
    adj.P.Val        = numeric(0),
    effect_threshold = numeric(0),
    sig              = logical(0),
    dir              = character(0),
    skip_reason      = as.character(reason)
  )
}

tp_run_block <- function(expr_mat,
                         meta,
                         block_id,
                         fdr_cut    = 0.05,
                         min_effect = 0.3) {

  # --- schema guard (prevents silent drift) ---
  assert_required_cols(
    meta,
    c("sample_id", "condition", "group_type", "timepoint", "block"),
    df_name = "meta"
  )

  # ---- subset meta to one block ----
  sub_meta <- meta[meta$block == block_id, , drop = FALSE]
  if (nrow(sub_meta) == 0L) {
    return(tp_empty_result(block_id, condition = NA_character_, reason = "no_samples"))
  }

  block_conditions <- unique(sub_meta$condition)
  res_list <- list()

  for (cond in block_conditions) {

    subc <- sub_meta[sub_meta$condition == cond, , drop = FALSE]

    if (nrow(subc) < 3L) {
      res_list[[length(res_list) + 1L]] <-
        tp_empty_result(block_id, cond, "too_few_samples_in_condition")
      next
    }

    subc$group_type <- tolower(as.character(subc$group_type))
    is_ctrl  <- subc$group_type == "control"
    is_treat <- !is_ctrl

    if (sum(is_ctrl) < 2L) {
      res_list[[length(res_list) + 1L]] <- tp_empty_result(block_id, cond, "too_few_controls")
      next
    }
    if (sum(is_treat) < 1L) {
      res_list[[length(res_list) + 1L]] <- tp_empty_result(block_id, cond, "no_treatments")
      next
    }

    tp_vec <- as.character(subc$timepoint)
    tps_treat <- sort(unique(tp_vec[is_treat]))
    tps_treat <- tps_treat[!is.na(tps_treat) & nzchar(tps_treat)]

    if (length(tps_treat) == 0L) {
      res_list[[length(res_list) + 1L]] <- tp_empty_result(block_id, cond, "no_valid_treatment_timepoints")
      next
    }

    # subset expression once per block+condition (safer than re-indexing expr_mat repeatedly)
    block_cond_samples <- subc$sample_id
    X_block_cond <- expr_mat[, block_cond_samples, drop = FALSE]

    for (tp in tps_treat) {

      idx_treat_tp <- which(tp_vec == tp & is_treat)
      idx_ctrl     <- which(is_ctrl)

      if (length(idx_treat_tp) < 2L) {
        res_list[[length(res_list) + 1L]] <-
          tp_empty_result(block_id, cond, paste0("too_few_treatments_tp_", tp), timepoint = tp)
        next
      }

      use_idx <- c(idx_ctrl, idx_treat_tp)
      X_sub <- X_block_cond[, use_idx, drop = FALSE]

      group <- rep("control", length(use_idx))
      group[seq_along(idx_treat_tp) + length(idx_ctrl)] <- "treat"
      group <- factor(group, levels = c("control", "treat"))

      # remove zero-variance genes in this contrast
      rv <- apply(X_sub, 1, var, na.rm = TRUE)
      keep <- is.finite(rv) & rv > 0

      if (sum(keep) < 50L) {
        res_list[[length(res_list) + 1L]] <-
          tp_empty_result(block_id, cond, paste0("too_few_variable_genes_tp_", tp), timepoint = tp)
        next
      }

      X_sub2 <- X_sub[keep, , drop = FALSE]

      design <- model.matrix(~ group)
      colnames(design) <- c("Intercept", "treat_vs_ctrl")

      fit <- limma::lmFit(X_sub2, design)
      fit <- limma::eBayes(fit)

      tt <- limma::topTable(fit, coef = "treat_vs_ctrl", number = Inf, sort.by = "none")
      abs_lfc <- abs(tt$logFC)

      raw_thr <- median(abs_lfc, na.rm = TRUE) + mad(abs_lfc, na.rm = TRUE)
      effect_thr <- max(raw_thr, min_effect)

      sig_flag <- (tt$adj.P.Val <= fdr_cut) & (abs_lfc >= effect_thr)

      dir_flag <- ifelse(
        sig_flag & tt$logFC > 0, "up",
        ifelse(sig_flag & tt$logFC < 0, "down", "ns")
      )

      contrast_id <- paste(block_id, cond, tp, sep = "|")

      res_tp <- tt %>%
        tibble::rownames_to_column("gene") %>%
        mutate(
          block            = as.character(block_id),
          condition        = as.character(cond),
          timepoint        = as.character(tp),
          contrast_id      = contrast_id,
          effect_threshold = effect_thr,
          sig              = sig_flag,
          dir              = dir_flag,
          skip_reason      = NA_character_
        )

      res_list[[length(res_list) + 1L]] <- res_tp
    }
  }

  if (length(res_list) == 0L) {
    return(tp_empty_result(block_id, condition = NA_character_, reason = "no_valid_comparisons"))
  }

  bind_rows(res_list)
}

