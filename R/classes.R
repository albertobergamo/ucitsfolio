# Tolerance used for weight checks throughout the package.
weight_tol <- 1e-8

#' Asset class
#'
#' A single financial instrument.
#'
#' @slot ticker Non-empty single string identifying the instrument.
#' @slot asset_class Single string, e.g. `"equity"` or `"bond"`.
#' @slot issuer Single string naming the issuer (used for UCITS aggregation).
#' @examples
#' Asset("AAA", "equity", "Issuer A")
#' @export
setClass("Asset",
  representation(ticker = "character", asset_class = "character",
                 issuer = "character"),
  validity = function(object) {
    errors <- character()
    for (s in c("ticker", "asset_class", "issuer")) {
      v <- methods::slot(object, s)
      if (length(v) != 1 || is.na(v) || !nzchar(v))
        errors <- c(errors, paste0(s, " must be a non-empty single string"))
    }
    if (length(errors) == 0) TRUE else errors
  }
)

#' Create an Asset
#'
#' @param ticker Ticker symbol.
#' @param asset_class Asset class label.
#' @param issuer Issuer name. Defaults to the ticker.
#' @return An [Asset-class] object.
#' @examples
#' Asset("AAA", "equity", "Issuer A")
#' @export
Asset <- function(ticker, asset_class = "equity", issuer = ticker) {
  new("Asset", ticker = ticker, asset_class = asset_class, issuer = issuer)
}

#' @describeIn Asset-class Print a short summary.
#' @param object An object.
#' @export
setMethod("show", "Asset", function(object) {
  cat("Asset:", object@ticker, "\n")
  cat("  Class: ", object@asset_class, "\n")
  cat("  Issuer:", object@issuer, "\n")
})

#' Portfolio class
#'
#' Assets with weights. Weights must be finite, match the number of assets
#' and sum to 1 (tolerance 1e-8).
#'
#' @slot assets List of [Asset-class] objects (at least two).
#' @slot weights Numeric vector, one weight per asset.
#' @examples
#' Portfolio(list(Asset("A"), Asset("B")), c(0.6, 0.4))
#' @export
setClass("Portfolio",
  representation(assets = "list", weights = "numeric"),
  validity = function(object) {
    errors <- character()
    n <- length(object@assets)
    if (n < 2)
      errors <- c(errors, "portfolio must contain at least 2 assets")
    if (!all(vapply(object@assets, is, logical(1), "Asset")))
      errors <- c(errors, "all elements of assets must be Asset objects")
    if (length(object@weights) != n)
      errors <- c(errors, "weights length must match number of assets")
    if (!all(is.finite(object@weights)))
      errors <- c(errors, "weights must be finite")
    else if (abs(sum(object@weights) - 1) > weight_tol)
      errors <- c(errors, "weights must sum to 1")
    if (length(errors) == 0) TRUE else errors
  }
)

#' Create a Portfolio
#'
#' @param assets List of [Asset-class] objects.
#' @param weights Numeric weights summing to 1.
#' @return A [Portfolio-class] object.
#' @examples
#' Portfolio(list(Asset("A"), Asset("B")), c(0.6, 0.4))
#' @export
Portfolio <- function(assets, weights) {
  new("Portfolio", assets = assets, weights = as.numeric(weights))
}

#' @describeIn Portfolio-class Print a short summary.
#' @param object An object.
#' @export
setMethod("show", "Portfolio", function(object) {
  tickers <- vapply(object@assets, function(a) a@ticker, character(1))
  cat("Portfolio:", length(tickers), "assets\n")
  for (i in seq_along(tickers))
    cat(sprintf("  %-10s %7.2f%%\n", tickers[i], 100 * object@weights[i]))
})

#' Strategy class
#'
#' @slot name Strategy name (single string).
#' @slot optimiser Function computing weights.
#' @slot constraints List of [Constraint-class] objects the strategy must
#'   respect; [backtest()] logs compliance against them.
#' @slot rebalance_every Rebalance period in rows of the return matrix
#'   (positive integer).
#' @examples
#' Strategy("equal weight", function(n) rep(1 / n, n),
#'          constraints = list(LongOnly()), rebalance_every = 21)
#' @export
setClass("Strategy",
  representation(name = "character", optimiser = "function",
                 constraints = "list", rebalance_every = "numeric"),
  validity = function(object) {
    errors <- character()
    if (length(object@name) != 1 || is.na(object@name) || !nzchar(object@name))
      errors <- c(errors, "name must be a non-empty single string")
    if (!all(vapply(object@constraints, is, logical(1), "Constraint")))
      errors <- c(errors, "constraints must be a list of Constraint objects")
    r <- object@rebalance_every
    if (length(r) != 1 || is.na(r) || r != round(r) || r < 1)
      errors <- c(errors, "rebalance_every must be a positive integer")
    if (length(errors) == 0) TRUE else errors
  }
)

#' Create a Strategy
#'
#' @param name Strategy name.
#' @param optimiser Function computing weights.
#' @param constraints List of [Constraint-class] objects (default none).
#' @param rebalance_every Rebalance every this many rows (positive integer,
#'   default 21).
#' @return A [Strategy-class] object.
#' @examples
#' Strategy("equal weight", function(n) rep(1 / n, n),
#'          constraints = list(LongOnly()), rebalance_every = 21)
#' @export
Strategy <- function(name, optimiser, constraints = list(), rebalance_every = 21) {
  new("Strategy", name = name, optimiser = optimiser,
      constraints = constraints, rebalance_every = as.numeric(rebalance_every))
}

#' @describeIn Strategy-class Print a short summary.
#' @param object An object.
#' @export
setMethod("show", "Strategy", function(object) {
  cat("Strategy:", object@name, "\n")
  cat("  Rebalance every:", object@rebalance_every, "rows\n")
  cat("  Constraints:", length(object@constraints), "\n")
})
