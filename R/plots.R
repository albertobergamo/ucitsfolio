# Palette ported from the legacy toolkit (portfolio_colors).
plot_palette <- c("#2C3E50", "#E74C3C", "#3498DB", "#2ECC71", "#F39C12",
                  "#9B59B6", "#1ABC9C", "#E67E22", "#34495E", "#16A085")

require_ggplot2 <- function() {
  if (!requireNamespace("ggplot2", quietly = TRUE))
    stop("Package 'ggplot2' is required for plotting; install it with ",
         "install.packages(\"ggplot2\").", call. = FALSE)
  invisible(TRUE)
}

plot_theme <- function() {
  ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold"),
                   plot.subtitle = ggplot2::element_text(colour = "grey40"),
                   panel.grid.minor = ggplot2::element_blank(),
                   legend.position = "bottom")
}

# Accept one BacktestResult or a list of them; return a list named by strategy.
as_result_list <- function(x) {
  if (is(x, "BacktestResult")) x <- list(x)
  if (!is.list(x) || length(x) == 0 ||
      !all(vapply(x, is, logical(1), "BacktestResult")))
    stop("x must be a BacktestResult or a list of BacktestResult objects",
         call. = FALSE)
  names(x) <- make.unique(vapply(x, function(r) r@strategy_name, character(1)))
  x
}

# x-axis values: dates if the index parses as dates, else period numbers.
result_x <- function(res) {
  d <- tryCatch(as.Date(res@index), error = function(e) rep(NA, length(res@index)))
  if (anyNA(d)) seq_along(res@index) else d
}

#' Plot the constrained efficient frontier
#'
#' Traces the frontier by solving [optimise_weights()] with the mean-variance
#' objective over a grid of risk-aversion coefficients, so every plotted point
#' satisfies `constraints`. Individual assets are shown as grey points and the
#' minimum-variance and maximum-Sharpe (risk-free rate 0) frontier portfolios
#' are highlighted. Requires \pkg{ggplot2}.
#'
#' @param mu Numeric vector of expected returns per period.
#' @param sigma Covariance matrix of the returns (see [cov_estimate()]).
#' @param constraints List of [Constraint-class] objects.
#' @param assets List of [Asset-class] objects, one per element of `mu`
#'   (default `NULL`: every asset is its own issuer). Also used for labels.
#' @param n_points Number of risk-aversion values on the grid (at least 5).
#' @param periods_per_year Used to annualise returns and volatility; use 1 to
#'   keep per-period units.
#' @param label_assets Label the individual assets with their tickers.
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   x <- sim_returns[, 1:20]
#'   plot_frontier(colMeans(x), cov_estimate(x, "ledoit_wolf"),
#'                 list(LongOnly(), BoxConstraint(0, 0.25)),
#'                 assets = unname(sim_assets[1:20]), n_points = 15)
#' }
#' @export
plot_frontier <- function(mu, sigma, constraints = list(), assets = NULL,
                          n_points = 25, periods_per_year = 52,
                          label_assets = TRUE) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  if (!is.numeric(n_points) || length(n_points) != 1 || n_points < 5)
    stop("n_points must be a number >= 5", call. = FALSE)
  if (!is.numeric(periods_per_year) || length(periods_per_year) != 1 ||
      periods_per_year < 1)
    stop("periods_per_year must be a number >= 1", call. = FALSE)
  # risk aversion from near-zero (return seeking) to very large (min variance)
  gammas <- c(10^seq(-1, 3, length.out = n_points - 1), 1e6)
  pts <- lapply(gammas, function(g) {
    w <- tryCatch(optimise_weights(mu, sigma, constraints, "mean_variance",
                                   risk_aversion = g, assets = assets),
                  error = function(e) NULL)
    if (is.null(w)) return(NULL)
    data.frame(ret = sum(w * mu) * periods_per_year,
               vol = sqrt(drop(t(w) %*% sigma %*% w) * periods_per_year))
  })
  fr <- do.call(rbind, pts)
  if (is.null(fr) || nrow(fr) == 0)
    stop("no feasible frontier portfolio; check the constraints", call. = FALSE)
  fr <- fr[!duplicated(round(fr, 10)), , drop = FALSE]
  fr <- fr[order(fr$vol), , drop = FALSE]
  min_var <- fr[which.min(fr$vol), , drop = FALSE]
  max_sh <- fr[which.max(fr$ret / fr$vol), , drop = FALSE]
  special <- rbind(cbind(min_var, what = "Min variance"),
                   cbind(max_sh, what = "Max Sharpe"))

  tick <- if (!is.null(assets)) vapply(assets, function(a) a@ticker, character(1))
          else if (!is.null(names(mu))) names(mu) else paste0("A", seq_along(mu))
  as_df <- data.frame(ticker = tick, ret = mu * periods_per_year,
                      vol = sqrt(diag(sigma) * periods_per_year))

  p <- ggplot2::ggplot(fr, ggplot2::aes(x = .data$vol, y = .data$ret)) +
    ggplot2::geom_point(data = as_df, colour = "grey55", size = 2) +
    ggplot2::geom_path(linewidth = 1.1, colour = plot_palette[1]) +
    ggplot2::geom_point(data = special, ggplot2::aes(shape = .data$what,
                                                     colour = .data$what),
                        size = 4) +
    ggplot2::scale_colour_manual(values = c("Min variance" = plot_palette[3],
                                            "Max Sharpe" = plot_palette[2])) +
    ggplot2::labs(title = "Constrained efficient frontier",
                  subtitle = "Frontier portfolios satisfy all constraints; grey = single assets",
                  x = "Volatility", y = "Expected return",
                  colour = NULL, shape = NULL) +
    plot_theme()
  if (label_assets)
    p <- p + ggplot2::geom_text(data = as_df, ggplot2::aes(label = .data$ticker),
                                colour = "grey40", size = 2.6, vjust = -0.8,
                                check_overlap = TRUE)
  p
}

#' Plot weights over time
#'
#' Stacked area chart of the weights held during a backtest. The `top_n`
#' assets with the highest average weight are shown individually, the rest are
#' pooled as "Other". Requires \pkg{ggplot2}.
#'
#' @param x A [BacktestResult-class], or a list of them (one facet each).
#' @param top_n Number of assets shown individually (1 to 9).
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
#'                  rebalance_every = 13)
#'   res <- backtest(sim_returns[, 1:12], st, window = 52)
#'   plot_weights(res, top_n = 5)
#' }
#' @export
plot_weights <- function(x, top_n = 8) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  if (!is.numeric(top_n) || length(top_n) != 1 || top_n < 1 || top_n > 9)
    stop("top_n must be a number between 1 and 9", call. = FALSE)
  res <- as_result_list(x)
  dat <- do.call(rbind, lapply(names(res), function(nm) {
    r <- res[[nm]]; w <- r@weights
    if (is.null(colnames(w))) colnames(w) <- paste0("V", seq_len(ncol(w)))
    keep <- names(sort(colMeans(w), decreasing = TRUE))[seq_len(min(top_n, ncol(w)))]
    other <- rowSums(w[, setdiff(colnames(w), keep), drop = FALSE])
    long <- data.frame(
      strategy = nm, x = rep(result_x(r), length(keep) + 1),
      asset = rep(c(keep, "Other"), each = nrow(w)),
      weight = c(as.vector(w[, keep, drop = FALSE]), other),
      stringsAsFactors = FALSE)
    long
  }))
  lev <- c(setdiff(unique(dat$asset), "Other"), "Other")
  dat$asset <- factor(dat$asset, levels = lev)
  cols <- c(plot_palette[seq_len(length(lev) - 1)], "grey70")
  names(cols) <- lev
  p <- ggplot2::ggplot(dat, ggplot2::aes(x = .data$x, y = .data$weight,
                                         fill = .data$asset)) +
    ggplot2::geom_area(alpha = 0.9, colour = "white", linewidth = 0.1) +
    ggplot2::scale_fill_manual(values = cols) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(round(100 * v), "%")) +
    ggplot2::labs(title = "Portfolio weights", x = NULL, y = "Weight", fill = NULL) +
    plot_theme()
  if (length(res) > 1) p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$strategy), ncol = 1)
  p
}

#' Plot drawdown
#'
#' Underwater plot of the net returns of a backtest: the percentage decline of
#' wealth from its running maximum (starting wealth 1). Requires \pkg{ggplot2}.
#'
#' @param x A [BacktestResult-class], or a list of them (overlaid by strategy).
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
#'                  rebalance_every = 13)
#'   plot_drawdown(backtest(sim_returns[, 1:12], st, window = 52))
#' }
#' @export
plot_drawdown <- function(x) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  res <- as_result_list(x)
  dat <- do.call(rbind, lapply(names(res), function(nm) {
    r <- res[[nm]]
    wealth <- cumprod(1 + r@returns)
    data.frame(strategy = nm, x = result_x(r),
               drawdown = wealth / cummax(c(1, wealth))[-1] - 1,
               stringsAsFactors = FALSE)
  }))
  p <- ggplot2::ggplot(dat, ggplot2::aes(x = .data$x, y = .data$drawdown,
                                         colour = .data$strategy,
                                         fill = .data$strategy)) +
    ggplot2::geom_area(alpha = 0.25, position = "identity", linewidth = 0.5) +
    ggplot2::scale_colour_manual(values = plot_palette) +
    ggplot2::scale_fill_manual(values = plot_palette) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(round(100 * v), "%")) +
    ggplot2::labs(title = "Drawdown", x = NULL, y = "Drawdown",
                  colour = NULL, fill = NULL) +
    plot_theme()
  if (length(res) == 1) p <- p + ggplot2::theme(legend.position = "none")
  p
}
