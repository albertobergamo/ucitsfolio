#' Constrained portfolio optimisation
#'
#' Solves a quadratic programme with [quadprog::solve.QP()]. Weights always sum
#' to 1. [LongOnly()], [FullInvestment()], [BoxConstraint()] and [GroupCap()]
#' enter the QP directly. [Ucits51040()] is non-convex and is handled by a
#' heuristic that works on **issuer** sums: the QP has one row per issuer,
#' `sum(w[issuer]) <= cap_k`, with `cap_k` initially `max`; while the summed
#' weight of issuers above `single` exceeds `aggregate`, the smallest issuer
#' above `single` is demoted (its cap set to `single`) and the QP is re-solved.
#' A UCITS constraint implies long-only. If the demotion loop cannot reach a
#' compliant solution the function stops with a heuristic-failure error; it
#' never returns non-compliant weights.
#'
#' The returned weights are verified against every constraint with
#' [is_satisfied()] on the real `assets`, so they are compliant, but with UCITS
#' they are **not guaranteed to be globally optimal**.
#'
#' @param mu Numeric vector of expected returns (length N).
#' @param sigma N x N covariance matrix (see [cov_estimate()]).
#' @param constraints A list of [Constraint-class] objects.
#' @param objective `"min_variance"` (minimise `w' Sigma w`) or
#'   `"mean_variance"` (maximise `mu' w - risk_aversion / 2 * w' Sigma w`).
#' @param risk_aversion Positive risk-aversion coefficient (mean-variance only).
#' @param assets List of [Asset-class] objects, one per element of `mu`, whose
#'   `issuer` fields define the issuers for UCITS. Default `NULL`: every asset
#'   is its own issuer.
#' @return Numeric weight vector with attribute `"iterations"` (number of QPs
#'   solved).
#' @examples
#' set.seed(1)
#' x <- matrix(rnorm(60 * 20, 0.005, 0.04), 60, 20)
#' sigma <- cov_estimate(x, "ledoit_wolf")
#' w <- optimise_weights(colMeans(x), sigma,
#'                       list(LongOnly(), FullInvestment(), Ucits51040()),
#'                       objective = "mean_variance", risk_aversion = 5)
#' round(w, 3)
#'
#' # shared issuers (17 issuers; 5/10/40 needs at least 16): UCITS applies to
#' # issuer totals
#' iss <- paste0("I", c(1, 1, 1, 2, 2, 3:17))
#' assets <- lapply(1:20, function(i) Asset(paste0("A", i), "equity", iss[i]))
#' w2 <- optimise_weights(colMeans(x), sigma,
#'                        list(LongOnly(), Ucits51040()), assets = assets)
#' round(tapply(w2, vapply(assets, function(a) a@issuer, ""), sum), 3)
#' @export
optimise_weights <- function(mu, sigma, constraints = list(),
                             objective = c("min_variance", "mean_variance"),
                             risk_aversion = 1, assets = NULL) {
  objective <- match.arg(objective)
  n <- length(mu)
  if (!is.numeric(mu) || anyNA(mu) || n < 1)
    stop("mu must be a non-missing numeric vector", call. = FALSE)
  if (!is.matrix(sigma) || !identical(dim(sigma), c(n, n)) || anyNA(sigma))
    stop("sigma must be an N x N matrix matching mu", call. = FALSE)
  if (max(abs(sigma - t(sigma))) > 1e-8 * max(1, max(abs(sigma))))
    stop("sigma must be symmetric", call. = FALSE)
  if (!is.numeric(risk_aversion) || length(risk_aversion) != 1 || risk_aversion <= 0)
    stop("risk_aversion must be a single positive number", call. = FALSE)
  if (!all(vapply(constraints, is, logical(1), "Constraint")))
    stop("constraints must be a list of Constraint objects", call. = FALSE)
  if (is.null(assets)) assets <- lapply(seq_len(n), function(i) Asset(paste0("A", i)))
  if (!is.list(assets) || length(assets) != n ||
      !all(vapply(assets, is, logical(1), "Asset")))
    stop("assets must be a list of Asset objects, one per element of mu",
         call. = FALSE)
  issuer <- vapply(assets, function(a) a@issuer, character(1))
  sigma <- (sigma + t(sigma)) / 2
  ev <- eigen(sigma, symmetric = TRUE, only.values = TRUE)$values
  if (min(ev) <= 1e-10 * max(ev))
    stop("sigma is singular or not positive definite; use cov_estimate() with ",
         "method = \"ledoit_wolf\" or \"rmt_clip\"", call. = FALSE)

  # --- collect constraints ---
  lb <- rep(-Inf, n); ub <- rep(Inf, n)
  groups <- list(); ucits <- NULL
  for (cn in constraints) {
    if (is(cn, "LongOnly")) lb <- pmax(lb, 0)
    else if (is(cn, "BoxConstraint")) {
      if (!length(cn@lower) %in% c(1, n) || !length(cn@upper) %in% c(1, n))
        stop("BoxConstraint bounds must have length 1 or N", call. = FALSE)
      lb <- pmax(lb, rep_len(cn@lower, n)); ub <- pmin(ub, rep_len(cn@upper, n))
    } else if (is(cn, "GroupCap")) {
      if (length(cn@groups) != n)
        stop("GroupCap groups must have one label per asset", call. = FALSE)
      groups[[length(groups) + 1]] <- cn
    } else if (is(cn, "Ucits51040")) {
      if (!is.null(ucits)) stop("at most one Ucits51040 constraint", call. = FALSE)
      ucits <- cn; lb <- pmax(lb, 0)
    }
  }
  ub_box <- ub
  ucits_max <- if (is.null(ucits)) Inf else ucits@max
  iss_ind <- group_indicator(issuer)
  n_iss <- ncol(iss_ind)
  iss_cap <- rep(ucits_max, n_iss)  # issuer caps; demoted to `single` in the loop

  if (objective == "min_variance") { dmat <- sigma; dvec <- rep(0, n) }
  else { dmat <- risk_aversion * sigma; dvec <- mu }

  solve_once <- function(iss_cap) {
    amat <- matrix(1, n, 1); bvec <- 1
    fl <- is.finite(lb); fu <- is.finite(ub)
    if (any(fl)) { amat <- cbind(amat, diag(n)[, fl, drop = FALSE]); bvec <- c(bvec, lb[fl]) }
    if (any(fu)) { amat <- cbind(amat, -diag(n)[, fu, drop = FALSE]); bvec <- c(bvec, -ub[fu]) }
    for (g in groups) {
      rows <- group_rows(g@groups, g@cap)
      amat <- cbind(amat, rows$amat); bvec <- c(bvec, rows$bvec)
    }
    if (!is.null(ucits)) {
      rows <- group_rows(issuer, iss_cap)
      amat <- cbind(amat, rows$amat); bvec <- c(bvec, rows$bvec)
    }
    sol <- tryCatch(quadprog::solve.QP(dmat, dvec, amat, bvec, meq = 1),
                    error = function(e) NULL)
    if (is.null(sol)) return(NULL)
    w <- sol$solution
    w[abs(w) < 1e-12] <- 0
    w
  }

  tol <- weight_tol
  iterations <- 0L
  repeat {
    w <- solve_once(iss_cap); iterations <- iterations + 1L
    if (is.null(w))
      stop(infeasible_message(lb, ub_box, groups, ucits, issuer, iss_cap),
           call. = FALSE)
    if (is.null(ucits)) break
    iss_w <- as.numeric(crossprod(iss_ind, w))
    large <- which(iss_w > ucits@single + tol)
    if (sum(iss_w[large]) <= ucits@aggregate + tol) break
    k <- large[which.min(iss_w[large])]
    if (iterations > n_iss || iss_cap[k] <= ucits@single)
      stop("Ucits51040 heuristic failure: issuer demotion loop made no further ",
           "progress after ", iterations, " QPs; the problem may be feasible ",
           "but the heuristic cannot find a compliant solution", call. = FALSE)
    iss_cap[k] <- ucits@single
  }

  all_cons <- c(constraints, list(FullInvestment()))
  for (cn in all_cons) {
    r <- is_satisfied(cn, w, assets)
    if (!r)
      stop("optimiser result violates ", class(cn)[1], " (",
           paste(unique(attr(r, "violations")$rule), collapse = ", "),
           "); constraints may be infeasible or the heuristic failed",
           call. = FALSE)
  }
  names(w) <- names(mu)
  attr(w, "iterations") <- iterations
  w
}

# Indicator matrix (n x K) of group membership, columns in order of first appearance.
group_indicator <- function(groups) {
  u <- unique(groups)
  matrix(vapply(u, function(k) as.numeric(groups == k), numeric(length(groups))),
         nrow = length(groups), dimnames = list(NULL, u))
}

# QP rows (as >= constraints) for sum(w[group k]) <= cap_k; cap is recycled.
group_rows <- function(groups, cap) {
  ind <- group_indicator(groups)
  list(amat = -ind, bvec = -rep_len(cap, ncol(ind)))
}

# Name the most plausible binding rule when the QP is infeasible.
infeasible_message <- function(lb, ub_box, groups, ucits, issuer, iss_cap) {
  max_w <- if (is.null(ucits)) Inf else ucits@max
  issuers <- unique(issuer)
  cap_k <- vapply(seq_along(issuers), function(k) {
    idx <- issuer == issuers[k]
    min(sum(ub_box[idx]), sum(pmin(ub_box[idx], max_w)), iss_cap[k])
  }, numeric(1))
  total <- sum(cap_k)
  if (total < 1 - 1e-12) {
    # which bound sets each issuer's capacity (ties: Box, asset cap, issuer cap)
    label <- vapply(seq_along(issuers), function(k) {
      idx <- issuer == issuers[k]
      c("BoxConstraint", "Ucits51040 asset cap", "Ucits51040 issuer cap")[
        which.min(c(sum(ub_box[idx]), sum(pmin(ub_box[idx], max_w)), iss_cap[k]))]
    }, character(1))
    tb <- table(label)
    return(paste0("infeasible: caps limit the total weight to ", format(total),
                  " < 1; binding bound(s): ",
                  paste0(names(tb), " (", tb, " issuer", ifelse(tb > 1, "s", ""), ")",
                         collapse = ", ")))
  }
  if (sum(lb[is.finite(lb)]) > 1 + 1e-12)
    return("infeasible: lower bounds (LongOnly / BoxConstraint) sum to more than 1")
  for (g in groups) {
    cap_tot <- sum(vapply(unique(g@groups), function(k)
      min(g@cap, sum(ub_box[g@groups == k])), numeric(1)))
    if (cap_tot < 1 - 1e-12)
      return("infeasible: GroupCap limits cannot accommodate full investment")
  }
  if (!is.null(ucits))
    return(paste0("infeasible: Ucits51040 is probably binding (",
                  "too few issuers for the single/max/aggregate limits)"))
  "infeasible: constraints are inconsistent (binding rule unidentified)"
}
