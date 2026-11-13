#' Constrained efficient frontier
#'
#' Traces the frontier by solving [optimise_weights()] with the mean-variance
#' objective over a log grid of risk-aversion coefficients
#' (`g0 * 10^seq(-2, 3, length.out = n_points)`, `g0 = max(abs(mu)) /
#' mean(diag(sigma))`), so every point satisfies `constraints`. Failed solves
#' are dropped. Two exact points are added: the minimum-variance and the
#' maximum-Sharpe portfolio (with risk-free rate `rf`; omitted when undefined,
#' e.g. when no asset has `mu > rf`). Points are sorted by volatility and grid
#' points whose return lies below the running maximum (the inefficient branch)
#' are removed; the two exact points are always kept.
#'
#' @inheritParams optimise_weights
#' @param n_points Number of risk-aversion values on the grid (at least 2).
#' @return A data frame of class `c("efficient_frontier", "data.frame")` in
#'   per-period units with columns `ret`, `vol`, `sharpe = (ret - rf) / vol` and
#'   `kind` (`"frontier"`, `"min_variance"` or `"max_sharpe"`). Attributes:
#'   `"weights"` (matrix, one row per data row, columns named by ticker),
#'   `"assets"` (data frame with `ticker`, `ret`, `vol`) and `"rf"`.
#' @seealso [plot_frontier()]
#' @examples
#' x <- sim_returns[, 1:20]
#' fr <- efficient_frontier(colMeans(x), cov_estimate(x, "ledoit_wolf"),
#'                          list(LongOnly(), BoxConstraint(0, 0.25)),
#'                          assets = unname(sim_assets[1:20]), n_points = 15)
#' head(fr)
#' @export
efficient_frontier <- function(mu, sigma, constraints = list(), assets = NULL,
                               n_points = 40, rf = 0) {
  if (!is.numeric(n_points) || length(n_points) != 1 || n_points < 2)
    stop("n_points must be a number >= 2", call. = FALSE)
  if (!is.numeric(rf) || length(rf) != 1 || !is.finite(rf))
    stop("rf must be a single finite number", call. = FALSE)
  if (!is.numeric(mu) || !is.matrix(sigma) || length(mu) != nrow(sigma))
    stop("mu must be numeric and sigma an N x N matrix matching mu", call. = FALSE)
  n <- length(mu)
  tick <- if (!is.null(assets) && is.list(assets) && length(assets) == n)
    vapply(assets, function(a) a@ticker, character(1))
  else if (!is.null(names(mu))) names(mu) else paste0("A", seq_len(n))

  solve1 <- function(...) tryCatch(optimise_weights(mu, sigma, constraints,
                                                    assets = assets, ...),
                                   error = function(e) NULL)
  g0 <- max(abs(mu)) / mean(diag(sigma))
  if (!is.finite(g0) || g0 <= 0) g0 <- 1
  gammas <- g0 * 10^seq(-2, 3, length.out = n_points)
  grid <- lapply(gammas, function(g)
    solve1(objective = "mean_variance", risk_aversion = g))
  exact <- list(solve1(objective = "min_variance"),
                solve1(objective = "max_sharpe", rf = rf))
  ws <- c(grid, exact)
  kind <- c(rep("frontier", length(grid)), "min_variance", "max_sharpe")
  ok <- !vapply(ws, is.null, logical(1))
  if (!any(ok))
    stop("no feasible frontier portfolio; check the constraints", call. = FALSE)
  ws <- ws[ok]; kind <- kind[ok]
  wmat <- do.call(rbind, lapply(ws, as.numeric))
  colnames(wmat) <- tick
  fr <- data.frame(ret = as.numeric(wmat %*% mu),
                   vol = sqrt(rowSums((wmat %*% sigma) * wmat)),
                   kind = kind, stringsAsFactors = FALSE)
  # grid points duplicating an exact point add nothing
  is_ex <- fr$kind != "frontier"
  dup <- !is_ex & vapply(seq_len(nrow(fr)), function(i)
    any(abs(fr$ret[i] - fr$ret[is_ex]) < 1e-10 & abs(fr$vol[i] - fr$vol[is_ex]) < 1e-10),
    logical(1))
  fr <- fr[!dup, , drop = FALSE]; wmat <- wmat[!dup, , drop = FALSE]
  o <- order(fr$vol, fr$ret)
  fr <- fr[o, , drop = FALSE]; wmat <- wmat[o, , drop = FALSE]
  # efficient branch only (exact points always kept)
  prev_max <- c(-Inf, cummax(fr$ret)[-nrow(fr)])
  keep <- fr$kind != "frontier" | fr$ret > prev_max + 1e-10
  fr <- fr[keep, , drop = FALSE]; wmat <- wmat[keep, , drop = FALSE]
  fr$sharpe <- (fr$ret - rf) / fr$vol
  fr <- fr[, c("ret", "vol", "sharpe", "kind")]
  rownames(fr) <- NULL; rownames(wmat) <- NULL
  attr(fr, "weights") <- wmat
  attr(fr, "assets") <- data.frame(ticker = tick, ret = as.numeric(mu),
                                   vol = sqrt(diag(sigma)),
                                   stringsAsFactors = FALSE)
  attr(fr, "rf") <- rf
  class(fr) <- c("efficient_frontier", "data.frame")
  fr
}
