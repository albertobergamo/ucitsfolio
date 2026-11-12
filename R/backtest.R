#' BacktestResult class
#'
#' Output of [backtest()].
#'
#' @slot weights Matrix (rows = backtested periods, columns = assets) of the
#'   weights held during each period, i.e. after any rebalance.
#' @slot returns Net portfolio returns (after costs), one per period.
#' @slot gross_returns Portfolio returns before costs.
#' @slot turnover Per-period turnover `sum(abs(target - drifted))`; 0 when not
#'   rebalancing. The first trade is made from cash, so its turnover is 1 for
#'   a long-only fully invested portfolio.
#' @slot compliance data.frame with columns `step`, `index`, `stage`
#'   (`"rebalance"` for target weights, `"drift"` for weights at the end of
#'   each period after drift), `constraint`, `satisfied`, `n_violations`.
#' @slot index Row labels (rownames of the returns, or row numbers).
#' @slot cost_bps Transaction cost in basis points per unit of turnover.
#' @slot strategy_name Name of the strategy.
#' @examples
#' set.seed(1)
#' x <- matrix(rnorm(80 * 3, 0.001, 0.01), 80, 3)
#' st <- Strategy("ew", function(returns, assets) rep(1 / ncol(returns), ncol(returns)),
#'                 rebalance_every = 10)
#' res <- backtest(x, st, window = 20)
#' res
#' @export
setClass("BacktestResult",
  representation(weights = "matrix", returns = "numeric",
                 gross_returns = "numeric", turnover = "numeric",
                 compliance = "data.frame", index = "character",
                 cost_bps = "numeric", strategy_name = "character"),
  validity = function(object) {
    m <- nrow(object@weights)
    if (length(object@returns) != m || length(object@gross_returns) != m ||
        length(object@turnover) != m || length(object@index) != m)
      return("returns, gross_returns, turnover, index and weights must have one entry per period")
    TRUE
  }
)

#' @describeIn BacktestResult-class Print a short summary.
#' @param object A [BacktestResult-class].
#' @export
setMethod("show", "BacktestResult", function(object) {
  cat("BacktestResult:", object@strategy_name, "\n")
  cat("  Periods:", length(object@returns),
      "| assets:", ncol(object@weights),
      "| cost:", object@cost_bps, "bps\n")
  cat("  Compliance log rows:", nrow(object@compliance), "\n")
})

# Validate an optimiser's output.
check_target_weights <- function(w, n) {
  if (!is.numeric(w) || length(w) != n || !all(is.finite(w)))
    stop("optimiser must return a finite numeric vector with one weight per asset",
         call. = FALSE)
  if (abs(sum(w) - 1) > weight_tol)
    stop("optimiser weights must sum to 1 (tolerance 1e-8)", call. = FALSE)
  unname(as.numeric(w))
}

# One compliance-log block: one row per constraint.
log_block <- function(constraints, w, assets, step, index, stage) {
  if (length(constraints) == 0) return(NULL)
  do.call(rbind, lapply(constraints, function(cn) {
    r <- is_satisfied(cn, w, assets)
    data.frame(step = step, index = index, stage = stage,
               constraint = class(cn)[1], satisfied = as.logical(r),
               n_violations = nrow(attr(r, "violations")),
               stringsAsFactors = FALSE)
  }))
}

#' Rolling-window backtest
#'
#' At each rebalance row `t` the strategy's optimiser is called as
#' `optimiser(returns[(t - window):(t - 1), , drop = FALSE], assets)`, so the
#' weights at `t` use only rows `t - window` to `t - 1`. The first rebalance is
#' at row `window + 1`, then every `strategy@rebalance_every` rows. Between rebalances
#' weights drift with the (simple) returns. Cost is `cost_bps / 1e4 * turnover`,
#' subtracted from that period's return. Drift uses gross returns.
#'
#' The optimiser must return weights summing to 1 (tolerance 1e-8). Every
#' constraint in `strategy@constraints` is checked on the real `assets` at each rebalance
#' (target weights) and after each period's drift; breaches are logged, not
#' repaired.
#'
#' @param returns T x N numeric matrix of simple returns, no NA.
#' @param strategy A [Strategy-class]; its `optimiser` is `function(returns, assets)`,
#'   its `rebalance_every` sets the rebalance period in rows and its
#'   `constraints` are used for the compliance log.
#' @param assets List of [Asset-class] objects, one per column. If `NULL`, assets
#'   are built from the column names, each its own issuer.
#' @param window Number of past rows used by the optimiser (at least 2).
#' @param cost_bps Cost in basis points of turnover (default 0).
#' @return A [BacktestResult-class].
#' @examples
#' set.seed(1)
#' x <- matrix(rnorm(80 * 3, 0.001, 0.01), 80, 3)
#' st <- Strategy("ew", function(returns, assets) rep(1 / ncol(returns), ncol(returns)),
#'                 constraints = list(LongOnly(), BoxConstraint(0, 0.4)),
#'                 rebalance_every = 10)
#' res <- backtest(x, st, window = 20, cost_bps = 5)
#' summary(res, periods_per_year = 252)
#' @export
backtest <- function(returns, strategy, assets = NULL, window, cost_bps = 0) {
  if (!is.matrix(returns) || !is.numeric(returns) || anyNA(returns) ||
      !all(is.finite(returns)))
    stop("returns must be a finite numeric matrix without NA", call. = FALSE)
  if (!is(strategy, "Strategy")) stop("strategy must be a Strategy", call. = FALSE)
  n_t <- nrow(returns); n <- ncol(returns)
  constraints <- strategy@constraints
  rebalance_every <- strategy@rebalance_every
  pos_int <- function(x) is.numeric(x) && length(x) == 1 && !is.na(x) &&
    x == round(x) && x >= 1
  if (!pos_int(window) || window < 2) stop("window must be an integer >= 2", call. = FALSE)
  if (window >= n_t) stop("window must be smaller than nrow(returns)", call. = FALSE)
  if (!is.numeric(cost_bps) || length(cost_bps) != 1 || is.na(cost_bps) || cost_bps < 0)
    stop("cost_bps must be a single non-negative number", call. = FALSE)
  if (is.null(assets)) {
    nm <- if (is.null(colnames(returns))) paste0("V", seq_len(n)) else colnames(returns)
    assets <- lapply(nm, Asset)
  }
  if (!is.list(assets) || length(assets) != n ||
      !all(vapply(assets, is, logical(1), "Asset")))
    stop("assets must be a list of Asset objects, one per column of returns",
         call. = FALSE)

  labels <- if (is.null(rownames(returns))) as.character(seq_len(n_t)) else rownames(returns)
  rows <- (window + 1):n_t; m <- length(rows)
  wmat <- matrix(NA_real_, m, n, dimnames = list(labels[rows], colnames(returns)))
  turnover <- gross <- net <- numeric(m)
  logs <- vector("list", 2 * m)
  w_prev <- rep(0, n)  # start in cash

  for (i in seq_len(m)) {
    t <- rows[i]
    if ((i - 1) %% rebalance_every == 0) {
      w <- check_target_weights(
        strategy@optimiser(returns[(t - window):(t - 1), , drop = FALSE], assets), n)
      turnover[i] <- sum(abs(w - w_prev))
      logs[[2 * i - 1]] <- log_block(constraints, w, assets, i, labels[t], "rebalance")
    } else w <- w_prev
    wmat[i, ] <- w
    r <- returns[t, ]
    gross[i] <- sum(w * r)
    net[i] <- gross[i] - cost_bps / 1e4 * turnover[i]
    if (1 + gross[i] <= 0) stop("portfolio lost more than 100% at row ", t, call. = FALSE)
    w_prev <- w * (1 + r) / (1 + gross[i])
    logs[[2 * i]] <- log_block(constraints, w_prev, assets, i, labels[t], "drift")
  }
  comp <- do.call(rbind, logs)
  if (is.null(comp))
    comp <- data.frame(step = integer(), index = character(), stage = character(),
                       constraint = character(), satisfied = logical(),
                       n_violations = integer(), stringsAsFactors = FALSE)
  new("BacktestResult", weights = wmat, returns = net, gross_returns = gross,
      turnover = turnover, compliance = comp, index = labels[rows],
      cost_bps = cost_bps, strategy_name = strategy@name)
}
