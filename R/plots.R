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
                   plot.title.position = "plot",
                   panel.grid.major = ggplot2::element_line(colour = "grey92"),
                   panel.grid.minor = ggplot2::element_blank(),
                   strip.text = ggplot2::element_text(face = "bold", hjust = 0),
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

#' Plot constrained efficient frontiers
#'
#' Draws one or several frontiers from [efficient_frontier()]. Returns and
#' volatilities are annualised (`ret * periods_per_year`, `vol *
#' sqrt(periods_per_year)`). Individual assets are grey points; on each frontier
#' the minimum-variance point is a triangle and the maximum-Sharpe point a
#' diamond, both labelled. Asset labels use \pkg{ggrepel} when installed and
#' `check_overlap` otherwise. Requires \pkg{ggplot2}.
#'
#' @param x An `efficient_frontier` object, or a named list of them (overlaid,
#'   coloured by name; the asset cloud is taken from the first).
#' @param periods_per_year Annualisation factor; use 1 to keep per-period units.
#' @param label_assets Label the individual assets with their tickers.
#' @return A `ggplot` object.
#' @seealso [efficient_frontier()]
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   x <- sim_returns[, 1:20]
#'   sg <- cov_estimate(x, "ledoit_wolf")
#'   fr <- efficient_frontier(colMeans(x), sg,
#'                            list(LongOnly(), BoxConstraint(0, 0.25)),
#'                            assets = unname(sim_assets[1:20]), n_points = 15)
#'   plot_frontier(fr)
#' }
#' @export
plot_frontier <- function(x, periods_per_year = 52, label_assets = TRUE) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  if (inherits(x, "efficient_frontier")) x <- list(Frontier = x)
  if (!is.list(x) || inherits(x, "data.frame") || length(x) == 0 ||
      !all(vapply(x, inherits, logical(1), "efficient_frontier")))
    stop("x must be an efficient_frontier or a list of them; call ",
         "efficient_frontier() first", call. = FALSE)
  if (is.null(names(x)) || any(names(x) == ""))
    names(x) <- paste("Frontier", seq_along(x))
  if (!is.numeric(periods_per_year) || length(periods_per_year) != 1 ||
      periods_per_year < 1)
    stop("periods_per_year must be a number >= 1", call. = FALSE)
  ann <- function(d) data.frame(ret = d$ret * periods_per_year,
                                vol = d$vol * sqrt(periods_per_year))
  fr <- do.call(rbind, lapply(names(x), function(nm)
    cbind(ann(x[[nm]]), name = nm, kind = x[[nm]]$kind, stringsAsFactors = FALSE)))
  fr$name <- factor(fr$name, levels = names(x))
  special <- fr[fr$kind != "frontier", , drop = FALSE]
  special$label <- ifelse(special$kind == "min_variance", "Min variance", "Max Sharpe")
  a <- attr(x[[1]], "assets")
  as_df <- data.frame(ticker = a$ticker, ret = a$ret * periods_per_year,
                      vol = a$vol * sqrt(periods_per_year))
  pct <- function(v) paste0(round(100 * v, 1), "%")
  cols <- stats::setNames(rep_len(plot_palette, length(x)), names(x))

  p <- ggplot2::ggplot(fr, ggplot2::aes(x = .data$vol, y = .data$ret)) +
    ggplot2::geom_point(data = as_df, colour = "grey55", size = 2) +
    ggplot2::geom_path(ggplot2::aes(colour = .data$name), linewidth = 1.1) +
    ggplot2::geom_point(data = special[special$kind == "min_variance", ],
                        ggplot2::aes(colour = .data$name), shape = 17, size = 4) +
    ggplot2::geom_point(data = special[special$kind == "max_sharpe", ],
                        ggplot2::aes(colour = .data$name), shape = 18, size = 5) +
    ggplot2::scale_colour_manual(values = cols) +
    ggplot2::scale_x_continuous(labels = pct) +
    ggplot2::scale_y_continuous(labels = pct) +
    ggplot2::labs(title = "Constrained efficient frontier",
                  subtitle = if (length(x) > 1)
                    "Triangle = minimum variance, diamond = maximum Sharpe; grey = single assets"
                  else "Frontier portfolios satisfy all constraints; grey = single assets",
                  x = "Volatility (annualised)", y = "Expected return (annualised)",
                  colour = NULL) +
    plot_theme()
  if (length(x) == 1) {
    sp <- ggplot2::aes(label = .data$label, colour = .data$name)
    p <- if (requireNamespace("ggrepel", quietly = TRUE))
      p + ggrepel::geom_text_repel(data = special, mapping = sp, size = 3,
                                   show.legend = FALSE, min.segment.length = 0)
    else p + ggplot2::geom_text(data = special, mapping = sp, size = 3,
                                hjust = -0.15, vjust = 1.4, show.legend = FALSE)
  }
  if (label_assets) {
    lab <- ggplot2::aes(label = .data$ticker)
    p <- if (requireNamespace("ggrepel", quietly = TRUE))
      p + ggrepel::geom_text_repel(data = as_df, mapping = lab, colour = "grey40",
                                   size = 2.6, max.overlaps = Inf)
    else p + ggplot2::geom_text(data = as_df, mapping = lab, colour = "grey40",
                                size = 2.6, vjust = -0.8, check_overlap = TRUE)
  }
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
    (if (length(res) > 2) ggplot2::geom_line(linewidth = 0.6)
     else ggplot2::geom_area(alpha = 0.25, position = "identity", linewidth = 0.5)) +
    ggplot2::scale_colour_manual(values = plot_palette) +
    ggplot2::scale_fill_manual(values = plot_palette) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(round(100 * v), "%")) +
    ggplot2::labs(title = "Drawdown", x = NULL, y = "Drawdown",
                  colour = NULL, fill = NULL) +
    plot_theme()
  if (length(res) == 1) p <- p + ggplot2::theme(legend.position = "none")
  p
}

# Percentage label with one decimal, no scales dependency.
pct1 <- function(v) sprintf("%.1f%%", 100 * v)

#' Plot a weight allocation
#'
#' Horizontal bars of one weight vector, sorted by weight and labelled with
#' one-decimal percentages. Weights below `min_weight` are dropped. With
#' `ucits`, the bars are issuer totals: issuers above `ucits@single` get a
#' distinct fill, dashed vertical lines mark `ucits@single` and `ucits@max`,
#' and the subtitle reports the summed weight of the issuers above `single`
#' against `ucits@aggregate`. Requires \pkg{ggplot2}.
#'
#' @param weights Numeric weight vector.
#' @param assets Optional list of [Asset-class] objects, one per weight (labels
#'   are their tickers); otherwise `names(weights)` is used.
#' @param ucits Optional [Ucits51040-class] object; requires `assets`.
#' @param min_weight Weights (or issuer totals) below this are not drawn.
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   w <- rep(1 / 32, 32)
#'   plot_allocation(w, unname(sim_assets))
#'   plot_allocation(w, unname(sim_assets), ucits = Ucits51040())
#' }
#' @export
plot_allocation <- function(weights, assets = NULL, ucits = NULL, min_weight = 1e-4) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  if (!is.numeric(weights) || length(weights) == 0 || anyNA(weights))
    stop("weights must be a non-missing numeric vector", call. = FALSE)
  if (!is.numeric(min_weight) || length(min_weight) != 1 || is.na(min_weight))
    stop("min_weight must be a single number", call. = FALSE)
  if (!is.null(assets)) {
    if (!is.list(assets) || length(assets) != length(weights) ||
        !all(vapply(assets, is, logical(1), "Asset")))
      stop("assets must be a list of Asset objects, one per weight", call. = FALSE)
    labels <- vapply(assets, function(a) a@ticker, character(1))
  } else labels <- if (is.null(names(weights))) paste0("V", seq_along(weights)) else names(weights)
  w <- as.numeric(weights)
  if (!is.null(ucits)) {
    if (!is(ucits, "Ucits51040")) stop("ucits must be a Ucits51040 object", call. = FALSE)
    if (is.null(assets)) stop("assets are required when ucits is given", call. = FALSE)
    iss <- vapply(assets, function(a) a@issuer, character(1))
    tot <- tapply(w, iss, sum)
    labels <- names(tot); w <- as.numeric(tot)
  }
  keep <- w >= min_weight
  if (!any(keep)) stop("no weight is above min_weight", call. = FALSE)
  dat <- data.frame(label = labels[keep], weight = w[keep], stringsAsFactors = FALSE)
  dat <- dat[order(dat$weight), , drop = FALSE]
  dat$label <- factor(dat$label, levels = dat$label)
  if (is.null(ucits)) {
    p <- ggplot2::ggplot(dat, ggplot2::aes(x = .data$weight, y = .data$label)) +
      ggplot2::geom_col(fill = plot_palette[3], width = 0.7) +
      ggplot2::labs(title = "Portfolio allocation", x = "Weight", y = NULL)
  } else {
    lab_hi <- paste("Above", pct1(ucits@single))
    dat$group <- factor(ifelse(dat$weight > ucits@single + weight_tol, lab_hi, "Other issuers"),
                        levels = c(lab_hi, "Other issuers"))
    agg <- sum(dat$weight[dat$weight > ucits@single + weight_tol])
    p <- ggplot2::ggplot(dat, ggplot2::aes(x = .data$weight, y = .data$label,
                                           fill = .data$group)) +
      ggplot2::geom_col(width = 0.7) +
      ggplot2::geom_vline(xintercept = c(ucits@single, ucits@max),
                          linetype = "dashed", colour = "grey30") +
      ggplot2::scale_fill_manual(values = stats::setNames(
        c(plot_palette[2], plot_palette[3]), levels(dat$group)), drop = FALSE) +
      ggplot2::labs(title = "Allocation by issuer",
                    subtitle = sprintf("Issuers above %s: %s of the portfolio (limit %s)",
                                       gsub("\\.0%", "%", pct1(ucits@single)), pct1(agg),
                                       gsub("\\.0%", "%", pct1(ucits@aggregate))),
                    x = "Weight", y = NULL, fill = NULL)
  }
  p +
    ggplot2::geom_text(ggplot2::aes(label = pct1(.data$weight)), hjust = -0.1, size = 3) +
    ggplot2::scale_x_continuous(labels = function(v) paste0(round(100 * v, 1), "%"),
                                expand = ggplot2::expansion(mult = c(0, 0.12))) +
    plot_theme()
}

#' Plot growth of 1
#'
#' Wealth `cumprod(1 + returns)` of the net returns of a backtest, one line per
#' strategy. Requires \pkg{ggplot2}.
#'
#' @param x A [BacktestResult-class], or a list of them.
#' @param log_scale Use a log10 y axis.
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
#'                  rebalance_every = 13)
#'   plot_performance(backtest(sim_returns[, 1:12], st, window = 52))
#' }
#' @export
plot_performance <- function(x, log_scale = FALSE) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  res <- as_result_list(x)
  dat <- do.call(rbind, lapply(names(res), function(nm) {
    r <- res[[nm]]
    data.frame(strategy = nm, x = result_x(r), wealth = cumprod(1 + r@returns),
               stringsAsFactors = FALSE)
  }))
  p <- ggplot2::ggplot(dat, ggplot2::aes(x = .data$x, y = .data$wealth,
                                         colour = .data$strategy)) +
    ggplot2::geom_hline(yintercept = 1, colour = "grey70") +
    ggplot2::geom_line(linewidth = 0.9) +
    ggplot2::scale_colour_manual(values = plot_palette) +
    ggplot2::labs(title = "Cumulative performance (net of costs)", x = NULL,
                  y = "Growth of 1", colour = NULL) +
    plot_theme()
  if (isTRUE(log_scale)) p <- p + ggplot2::scale_y_log10()
  if (length(res) == 1) p <- p + ggplot2::theme(legend.position = "none")
  p
}

#' Plot a correlation heatmap
#'
#' Tiles of the correlation matrix (`stats::cov2cor()` of `sigma`), with a
#' diverging fill centred on 0. Assets are optionally ordered by average-linkage
#' hierarchical clustering on `1 - correlation`. Requires \pkg{ggplot2}.
#'
#' @param sigma Square symmetric covariance or correlation matrix.
#' @param cluster Order assets by hierarchical clustering.
#' @param show_values Print the correlations in the tiles.
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   plot_correlation(stats::cov(sim_returns[, 1:12]))
#' }
#' @export
plot_correlation <- function(sigma, cluster = TRUE, show_values = ncol(sigma) <= 15) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  if (!is.matrix(sigma) || !is.numeric(sigma) || nrow(sigma) != ncol(sigma) ||
      nrow(sigma) < 2 || anyNA(sigma) || !isSymmetric(unname(sigma)))
    stop("sigma must be a square symmetric numeric matrix (at least 2 x 2)",
         call. = FALSE)
  if (any(diag(sigma) <= 0)) stop("sigma must have a positive diagonal", call. = FALSE)
  cr <- stats::cov2cor(sigma)
  nm <- if (is.null(colnames(sigma))) paste0("V", seq_len(ncol(sigma))) else colnames(sigma)
  dimnames(cr) <- list(nm, nm)
  ord <- if (isTRUE(cluster))
    stats::hclust(stats::as.dist(1 - cr), "average")$order else seq_along(nm)
  cr <- cr[ord, ord]
  dat <- data.frame(row = factor(rep(rownames(cr), times = ncol(cr)), levels = rev(rownames(cr))),
                    col = factor(rep(colnames(cr), each = nrow(cr)), levels = colnames(cr)),
                    value = as.vector(cr))
  p <- ggplot2::ggplot(dat, ggplot2::aes(x = .data$col, y = .data$row, fill = .data$value)) +
    ggplot2::geom_tile(colour = "white") +
    ggplot2::scale_fill_gradient2(low = plot_palette[3], mid = "white",
                                  high = plot_palette[2], midpoint = 0,
                                  limits = c(-1, 1)) +
    ggplot2::coord_fixed() +
    ggplot2::labs(title = "Correlation", x = NULL, y = NULL, fill = NULL) +
    plot_theme() +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 90, hjust = 1, vjust = 0.5),
                   panel.grid.major = ggplot2::element_blank(),
                   legend.position = "right")
  if (isTRUE(show_values))
    p <- p + ggplot2::geom_text(ggplot2::aes(label = sprintf("%.2f", .data$value)),
                                size = 2.8)
  p
}

#' Plot constraint compliance over a backtest
#'
#' Tiles over time (x) by constraint (y) showing whether the drifted weights at
#' the end of each period satisfied the constraint; a rug on the x axis marks
#' the rebalance steps. The subtitle counts breached period-constraint pairs at
#' rebalance and after drift. Requires \pkg{ggplot2}.
#'
#' @param x A single [BacktestResult-class] of a strategy with constraints.
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
#'                  constraints = list(LongOnly(), BoxConstraint(0, 0.2)),
#'                  rebalance_every = 13)
#'   plot_compliance(backtest(sim_returns[, 1:12], st, window = 52))
#' }
#' @export
plot_compliance <- function(x) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  if (!is(x, "BacktestResult")) stop("x must be a single BacktestResult", call. = FALSE)
  cl <- x@compliance
  if (nrow(cl) == 0)
    stop("the compliance log is empty; the strategy has no constraints", call. = FALSE)
  xs <- result_x(x)
  breach <- function(stage) sum(!cl$satisfied[cl$stage == stage])
  subtitle <- sprintf("Breached period-constraint pairs: %d at rebalance, %d after drift",
                      breach("rebalance"), breach("drift"))
  dr <- cl[cl$stage == "drift", , drop = FALSE]
  # Repeated constraint classes get a numeric suffix so each has its own row.
  key <- paste(dr$step, dr$constraint)
  occ <- stats::ave(seq_along(key), key, FUN = seq_along)
  n_class <- tapply(occ, dr$constraint, max)
  dr$label <- ifelse(n_class[dr$constraint] > 1, paste0(dr$constraint, " #", occ),
                     dr$constraint)
  dr$x <- dr$step  # tiles on the period index: no gaps for uneven dates
  dr$status <- factor(ifelse(dr$satisfied, "Compliant", "Breach"),
                      levels = c("Compliant", "Breach"))
  dr$label <- factor(dr$label, levels = rev(unique(dr$label)))
  rb <- data.frame(x = unique(cl$step[cl$stage == "rebalance"]))
  if (inherits(xs, "Date")) {  # one label per calendar year, at its first period
    brk <- which(!duplicated(format(xs, "%Y")))
    brk_lab <- format(xs[brk], "%Y")
  } else {
    brk <- unique(round(pretty(range(dr$step), n = 6)))
    brk <- brk[brk >= 1 & brk <= length(xs)]
    brk_lab <- as.character(xs[brk])
  }
  ggplot2::ggplot(dr, ggplot2::aes(x = .data$x, y = .data$label, fill = .data$status)) +
    ggplot2::geom_tile() +
    ggplot2::geom_rug(data = rb, ggplot2::aes(x = .data$x), sides = "b",
                      inherit.aes = FALSE, colour = "grey30") +
    ggplot2::scale_x_continuous(breaks = brk, labels = brk_lab) +
    ggplot2::scale_fill_manual(values = c(Compliant = plot_palette[4],
                                          Breach = plot_palette[2]), drop = FALSE) +
    ggplot2::labs(title = "Constraint compliance after drift", subtitle = subtitle,
                  x = NULL, y = NULL, fill = NULL) +
    plot_theme()
}

#' Plot the eigenvalue spectrum of covariance estimators
#'
#' For each [cov_estimate()] method, the eigenvalues of the implied correlation
#' matrix against their rank on a log10 axis, with the Marchenko-Pastur upper
#' edge `(1 + sqrt(N / T))^2` as a dashed line. Eigenvalues below 1e-10 (the
#' null space of a singular sample covariance) are not drawn. Requires
#' \pkg{ggplot2}.
#'
#' @param returns A T x N numeric matrix of returns.
#' @return A `ggplot` object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   plot_spectrum(sim_returns[, 1:20])
#' }
#' @export
plot_spectrum <- function(returns) {
  require_ggplot2()
  .data <- ggplot2::.data  # pronoun for aes(); avoids an rlang import
  methods_all <- c(sample = "sample", ledoit_wolf = "ledoit_wolf", rmt_clip = "rmt_clip")
  dat <- do.call(rbind, lapply(names(methods_all), function(m) {
    cr <- stats::cov2cor(unclass(cov_estimate(returns, m)))
    ev <- eigen((cr + t(cr)) / 2, symmetric = TRUE, only.values = TRUE)$values
    data.frame(method = m, rank = seq_along(ev), eigenvalue = ev,
               stringsAsFactors = FALSE)
  }))
  dat <- dat[dat$eigenvalue >= 1e-10, , drop = FALSE]
  dat$method <- factor(dat$method, levels = names(methods_all))
  edge <- (1 + sqrt(ncol(returns) / nrow(returns)))^2
  ggplot2::ggplot(dat, ggplot2::aes(x = .data$rank, y = .data$eigenvalue,
                                    colour = .data$method)) +
    ggplot2::geom_hline(yintercept = edge, linetype = "dashed", colour = "grey40") +
    ggplot2::annotate("text", x = max(dat$rank), y = edge,
                      label = "Marchenko-Pastur upper edge", hjust = 1, vjust = -0.6,
                      size = 3, colour = "grey30") +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(size = 1.6) +
    ggplot2::scale_x_continuous(breaks = function(lim) {
      b <- pretty(lim); unique(b[b == round(b) & b >= 1])
    }) +
    ggplot2::scale_y_log10(labels = function(v)
      format(v, scientific = FALSE, trim = TRUE, drop0trailing = TRUE)) +
    ggplot2::scale_colour_manual(values = plot_palette[c(3, 2, 4)]) +
    ggplot2::labs(title = "Eigenvalue spectrum of the correlation matrix",
                  x = "Rank", y = "Eigenvalue (log scale)", colour = NULL) +
    plot_theme()
}
