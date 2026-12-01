#!/usr/bin/env Rscript

# Run from the repository root. Reads the existing fit and trade diagnostic.
# Constrains only the unit-weight problem, leaving the stored time weights fixed.
options(scipen = 999)

fit_target <- "synth_fit_no_time_varying_covariates"
data_dir <- file.path("data", "processed", "diagnostics")
baseline_dir <- file.path(data_dir, "paper_v4_brazil_sdid_no_covariates")
exposure_path <- file.path(
  data_dir, "brazil_sdid_predetermined_commodity_controls",
  "table_2_pre2009_commodity_exposure_by_country.csv"
)
summary_path <- file.path(baseline_dir, "main_summary.csv")
weights_path <- file.path(baseline_dir, "unit_weights.csv")
output_dir <- file.path(data_dir, "brazil_sdid_pre_china_balance")

fit <- targets::tar_read_raw(fit_target, store = "_targets")
setup <- attr(fit, "setup")
opts <- attr(fit, "opts")
stored_weights <- attr(fit, "weights")
years <- as.integer(colnames(setup$Y))
pre <- seq_len(setup$T0)
post <- seq.int(setup$T0 + 1L, length(years))
controls <- setup$Y[seq_len(setup$N0), , drop = FALSE]
brazil <- setup$Y[setup$N0 + 1L, ]
donors <- rownames(controls)
lambda <- stored_weights$lambda
zeta <- opts$zeta.omega
tolerance <- 1e-8

stopifnot(identical(years, 1997:2015), identical(years[post], 2009:2015),
          setup$N0 == 95L, nrow(setup$Y) == 96L, all(is.finite(setup$Y)),
          identical(rownames(setup$Y)[96L], "BRA"), !anyDuplicated(donors),
          dim(setup$X)[3] == 0L, isTRUE(opts$omega.intercept),
          is.finite(zeta), zeta > 0, all(lambda >= 0),
          abs(sum(lambda) - 1) < tolerance)

published <- readr::read_csv(summary_path, show_col_types = FALSE)
published_weights <- readr::read_csv(weights_path, show_col_types = FALSE)
stopifnot(nrow(published) == 1L, !anyDuplicated(published_weights$iso3c),
          setequal(donors, published_weights$iso3c),
          abs(published$estimate - as.numeric(fit)) < tolerance,
          max(abs(published_weights$unit_weight[match(donors, published_weights$iso3c)] -
                    stored_weights$omega)) < tolerance)

trade <- readr::read_csv(exposure_path, show_col_types = FALSE)
stopifnot(!anyDuplicated(trade$iso3c))
trade <- trade[match(c(donors, "BRA"), trade$iso3c), ]
stopifnot(identical(trade$iso3c, c(donors, "BRA")),
          all(trade$pre_window_start == 2004L), all(trade$pre_window_end == 2008L),
          all(trade$observed_years == 5L),
          all(is.finite(trade$pre_china_goods_share_mean)),
          all(trade$pre_china_goods_share_mean >= 0 & trade$pre_china_goods_share_mean <= 1))
china_pp <- stats::setNames(100 * trade$pre_china_goods_share_mean, trade$iso3c)
target_pp <- china_pp[["BRA"]]

solve_unit_weights <- function(eligible, target = NA_real_) {
  donor_pre <- controls[eligible, pre, drop = FALSE]
  design <- sweep(t(donor_pre), 2L, rowMeans(donor_pre), "-")
  response <- brazil[pre] - mean(brazil[pre])
  n <- length(eligible)
  equalities <- matrix(1, nrow = n, ncol = 1L)
  bounds <- 1
  if (!is.na(target)) {
    equalities <- cbind(equalities, china_pp[eligible])
    bounds <- c(bounds, target)
  }
  # Profiling out the intercept gives the centered SDiD unit-weight objective.
  solution <- quadprog::solve.QP(
    Dmat = 2 * (crossprod(design) / length(pre) + diag(zeta^2, n)),
    dvec = drop(2 * crossprod(design, response) / length(pre)),
    Amat = cbind(equalities, diag(n)),
    bvec = c(bounds, rep(0, n)), meq = length(bounds)
  )$solution
  stopifnot(all(is.finite(solution)), min(solution) >= -tolerance)
  omega <- stats::setNames(pmax(solution, 0), eligible)
  stopifnot(abs(sum(omega) - 1) < tolerance)
  if (!is.na(target)) stopifnot(abs(sum(omega * china_pp[eligible]) - target) < tolerance)
  omega
}

evaluate_weights <- function(omega) {
  eligible <- names(omega)
  y <- setup$Y[c(eligible, "BRA"), , drop = FALSE]
  gap <- unname(brazil - drop(crossprod(omega, controls[eligible, , drop = FALSE])))
  estimate <- mean(gap[post]) - sum(lambda * gap[pre])
  package_estimate <- synthdid::synthdid_estimate(
    y, length(eligible), length(pre), weights = list(omega = omega, lambda = lambda),
    update.omega = FALSE, update.lambda = FALSE
  )
  stopifnot(abs(estimate - as.numeric(package_estimate)) < tolerance)
  rmspe <- sqrt(mean((gap[pre] - mean(gap[pre]))^2))
  tibble::tibble(
    synthetic_china_share_pp = sum(omega * china_pp[eligible]),
    brazil_china_share_pp = target_pp,
    estimate = estimate, rmspe_pre = rmspe,
    unit_weight_objective = rmspe^2 + zeta^2 * sum(omega^2),
    n_donors = length(omega), n_positive = sum(omega > tolerance),
    n_effective = 1 / sum(omega^2), top_weight = max(omega),
    top_five_weight = sum(head(sort(omega, decreasing = TRUE), 5L)),
    weight_at_or_above_brazil = sum(omega[china_pp[eligible] >= target_pp])
  )
}

native_omega <- stats::setNames(stored_weights$omega, donors)
native <- evaluate_weights(native_omega)
qp_omega <- solve_unit_weights(donors)
qp <- evaluate_weights(qp_omega)
stopifnot(abs(native$rmspe_pre - published$rmspe_pre) < tolerance,
          abs(qp$estimate - native$estimate) < 1e-4,
          sum(abs(qp_omega - native_omega)) < 0.002,
          qp$unit_weight_objective <= native$unit_weight_objective + tolerance)

# Follow a fixed grid over the pre-treatment exposure gap. No post-treatment
# outcome enters the choice of target shares or the unit-weight optimization.
fractions <- seq(0.25, 1, by = 0.25)
targets_pp <- qp$synthetic_china_share_pp + fractions *
  (target_pp - qp$synthetic_china_share_pp)
grid_weights <- lapply(targets_pp, function(share) solve_unit_weights(donors, share))
all_weights <- c(list(native_omega, qp_omega), grid_weights)
names(all_weights) <- c("manuscript", "unconstrained_qp", paste0("balance_", fractions * 100))

summaries <- dplyr::bind_rows(lapply(all_weights, evaluate_weights), .id = "specification") |>
  dplyr::mutate(
    share_gap_closed = c(NA_real_, 0, fractions),
    target_share_pp = c(NA_real_, NA_real_, targets_pp),
    remaining_gap_pp = brazil_china_share_pp - synthetic_china_share_pp,
    .after = specification
  )
stopifnot(all(diff(summaries$unit_weight_objective[-1L]) >= -tolerance))

donor_weights <- dplyr::bind_rows(lapply(all_weights, function(omega) {
  tibble::tibble(iso3c = names(omega), unit_weight = unname(omega),
                 prior_china_share_pp = unname(china_pp[names(omega)]))
}), .id = "specification") |>
  dplyr::left_join(dplyr::select(trade, iso3c, country_name), by = "iso3c") |>
  dplyr::arrange(specification, dplyr::desc(unit_weight), iso3c)

# These removals are defined by exposure support, before examining the ATT.
high_exposure <- donors[china_pp[donors] >= target_pp]
stopifnot(length(high_exposure) > 1L)
exclusions <- c(list(character()), as.list(high_exposure), list(high_exposure))
donor_sensitivity <- dplyr::bind_rows(lapply(exclusions, function(excluded) {
  eligible <- setdiff(donors, excluded)
  support <- range(china_pp[eligible])
  feasible <- target_pp >= support[1] && target_pp <= support[2]
  row <- tibble::tibble(
    excluded_iso3c = paste(excluded, collapse = "+"),
    feasible = feasible, max_donor_china_share_pp = support[2],
    n_donors = length(eligible)
  )
  if (!feasible) return(row)
  result <- evaluate_weights(solve_unit_weights(eligible, target_pp))
  dplyr::bind_cols(row, dplyr::select(result, estimate, rmspe_pre, n_effective))
}))
stopifnot(isTRUE(all.equal(donor_sensitivity$estimate[1], tail(summaries$estimate, 1),
                          tolerance = tolerance)),
          all(donor_sensitivity$feasible[-nrow(donor_sensitivity)]),
          !tail(donor_sensitivity$feasible, 1L))

file_sha256 <- function(path) digest::digest(path, algo = "sha256", file = TRUE)
provenance <- tibble::tibble(
  input = c(paste("_targets", fit_target, sep = ": "), exposure_path, summary_path, weights_path),
  sha256 = c(digest::digest(fit, algo = "sha256"), file_sha256(exposure_path),
             file_sha256(summary_path), file_sha256(weights_path)),
  read_date = as.character(as.Date(Sys.time(), tz = "America/Sao_Paulo"))
)

dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
readr::write_csv(summaries, file.path(output_dir, "specifications.csv"))
readr::write_csv(donor_weights, file.path(output_dir, "unit_weights.csv"))
readr::write_csv(donor_sensitivity, file.path(output_dir, "donor_sensitivity.csv"))
readr::write_csv(provenance, file.path(output_dir, "inputs_sha256.csv"))
writeLines(capture.output(sessionInfo()), file.path(output_dir, "session_info.txt"))
print(summaries, n = Inf, width = Inf)
print(donor_sensitivity, n = Inf, width = Inf)
