#' Historical Value-at-Risk and Conditional VaR
#'
#' `var_historical()` is minus the empirical `(1 - level)` quantile of the
#' returns (type 1, no interpolation): with `x_(1) <= ... <= x_(n)` the sorted
#' returns and `p = round(1 - level, 12)`, it is `-x_(k)` with
#' `k = max(1, ceiling(n * p - 1e-9))`, computed explicitly because
#' `stats::quantile(type = 1)` can return `x_(k + 1)` when the floating-point
#' product `n * p` lies just above an integer (for example `n = 100`,
#' `level = 0.93`). `cvar_historical()` is minus the mean of the returns at or
#' below `x_(k)`. Both are reported as positive losses.
#'
#' @param returns Numeric vector of returns.
#' @param level Confidence level, e.g. 0.95.
#' @return A single number.
#' @examples
#' r <- -(1:100) / 100
#' var_historical(r, 0.95)
#' cvar_historical(r, 0.95)
#' @export
var_historical <- function(returns, level = 0.95) {
  check_returns_level(returns, level)
  x <- sort(returns)
  k <- max(1, ceiling(length(x) * round(1 - level, 12) - 1e-9))
  -unname(x[k])
}

#' @rdname var_historical
#' @export
cvar_historical <- function(returns, level = 0.95) {
  check_returns_level(returns, level)
  q <- -var_historical(returns, level)
  -mean(returns[returns <= q])
}

check_returns_level <- function(returns, level) {
  if (!is.numeric(returns) || length(returns) < 1 || anyNA(returns))
    stop("returns must be a non-empty numeric vector without NA", call. = FALSE)
  if (!is.numeric(level) || length(level) != 1 || level <= 0 || level >= 1)
    stop("level must be in (0, 1)", call. = FALSE)
}

#' @describeIn BacktestResult-class Performance metrics as a named numeric
#'   vector: `ann_return` (geometric), `ann_vol`, `sharpe`
#'   (`(ann_return - rf) / ann_vol`), `max_drawdown` (negative fraction),
#'   `mean_turnover` (per period, includes the first trade), `var_95`,
#'   `cvar_95`, `var_99`, `cvar_99` and `n_drift_breaches` (number of
#'   post-drift compliance-log rows that are not satisfied).
#' @param periods_per_year Periods per year, e.g. 252 for daily data.
#' @param rf Annual risk-free rate.
#' @param ... Unused.
#' @export
setMethod("summary", "BacktestResult",
  function(object, periods_per_year = 252, rf = 0, ...) {
    r <- object@returns; n <- length(r)
    if (n < 2) stop("need at least 2 periods", call. = FALSE)
    ann_return <- prod(1 + r)^(periods_per_year / n) - 1
    ann_vol <- stats::sd(r) * sqrt(periods_per_year)
    wealth <- cumprod(1 + r)
    max_dd <- min(wealth / cummax(c(1, wealth))[-1] - 1)
    cp <- object@compliance
    c(ann_return = ann_return, ann_vol = ann_vol,
      sharpe = (ann_return - rf) / ann_vol, max_drawdown = max_dd,
      mean_turnover = mean(object@turnover),
      var_95 = var_historical(r, 0.95), cvar_95 = cvar_historical(r, 0.95),
      var_99 = var_historical(r, 0.99), cvar_99 = cvar_historical(r, 0.99),
      n_drift_breaches = sum(cp$stage == "drift" & !cp$satisfied))
  })
