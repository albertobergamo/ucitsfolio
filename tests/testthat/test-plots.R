ew_result <- function() {
  st <- Strategy("ew", function(r, a) rep(1 / ncol(r), ncol(r)), rebalance_every = 13)
  backtest(sim_returns[, 1:12], st, window = 52)
}

test_that("sim data has the documented shape", {
  expect_equal(dim(sim_returns), c(260, 32))
  expect_length(sim_assets, 32)
  expect_equal(colnames(sim_returns), names(sim_assets))
  issuers <- vapply(sim_assets, function(a) a@issuer, "")
  expect_equal(length(unique(issuers)), 24)
  expect_equal(sum(table(issuers) == 2), 8)
  expect_true(all(vapply(sim_assets, function(a) a@asset_class, "") %in%
                    c("equity", "bond", "commodity")))
  expect_true(all(vapply(sim_assets, validObject, logical(1))))
})

test_that("plot_drawdown and plot_weights return ggplots", {
  skip_if_not_installed("ggplot2")
  res <- ew_result()
  expect_s3_class(plot_drawdown(res), "ggplot")
  expect_s3_class(plot_drawdown(list(res, res)), "ggplot")
  expect_s3_class(plot_weights(res, top_n = 4), "ggplot")
  expect_s3_class(plot_weights(list(a = res, b = res)), "ggplot")
  expect_no_error(ggplot2::ggplot_build(plot_drawdown(res)))
  expect_no_error(ggplot2::ggplot_build(plot_weights(res)))
  expect_error(plot_drawdown(1), "BacktestResult")
  expect_error(plot_weights(res, top_n = 20), "top_n")
})

test_that("plot_frontier returns a ggplot for one or several frontiers", {
  skip_if_not_installed("ggplot2")
  x <- sim_returns[, 1:20]
  sg <- cov_estimate(x, "ledoit_wolf")
  a <- unname(sim_assets[1:20])
  f1 <- efficient_frontier(colMeans(x), sg, list(LongOnly()), a, n_points = 8)
  f2 <- efficient_frontier(colMeans(x), sg, list(LongOnly(), BoxConstraint(0, 0.25)),
                           a, n_points = 8)
  p <- plot_frontier(f1)
  expect_s3_class(p, "ggplot")
  expect_no_error(ggplot2::ggplot_build(p))
  p2 <- plot_frontier(list(Long = f1, Boxed = f2), label_assets = FALSE)
  expect_s3_class(p2, "ggplot")
  expect_no_error(ggplot2::ggplot_build(p2))
  expect_error(plot_frontier(colMeans(x)), "efficient_frontier")
  expect_error(plot_frontier(list(f1, 1)), "efficient_frontier")
  expect_error(plot_frontier(f1, periods_per_year = 0), "periods_per_year")
})

test_that("V2-M3 plots return ggplots that build", {
  skip_if_not_installed("ggplot2")
  res <- ew_result()
  ok <- function(p) {
    expect_s3_class(p, "ggplot")
    expect_no_error(ggplot2::ggplot_build(p))
  }
  w <- rep(1 / 32, 32)
  ok(plot_allocation(w, unname(sim_assets)))
  ok(plot_allocation(setNames(c(0.6, 0.4, 0), c("a", "b", "c"))))
  p <- plot_allocation(w, unname(sim_assets), ucits = Ucits51040())
  ok(p)
  expect_equal(nrow(ggplot2::layer_data(p, 1)), 24)  # one bar per issuer
  expect_match(p$labels$subtitle, "Issuers above 5%")
  expect_error(plot_allocation(w, ucits = Ucits51040()), "assets")
  ok(plot_performance(res))
  ok(plot_performance(list(a = res, b = res), log_scale = TRUE))
  ok(plot_correlation(stats::cov(sim_returns[, 1:10])))
  ok(plot_correlation(stats::cor(sim_returns), show_values = FALSE))
  expect_error(plot_correlation(matrix(1, 2, 3)), "square")
  st <- Strategy("c", function(r, a) rep(1 / ncol(r), ncol(r)),
                 constraints = list(LongOnly(), BoxConstraint(0, 0.05)),
                 rebalance_every = 13)
  rc <- backtest(sim_returns[, 1:12], st, window = 52)
  ok(plot_compliance(rc))
  expect_match(plot_compliance(rc)$labels$subtitle, "Breached")
  expect_error(plot_compliance(res), "compliance")
  ok(plot_spectrum(sim_returns[, 1:20]))
  ok(plot_spectrum(sim_returns[1:15, 1:20]))  # T < N
})

test_that("plot_allocation uses the is_satisfied() tolerance for 'above'", {
  skip_if_not_installed("ggplot2")
  a <- unname(sim_assets)
  iss <- vapply(a, function(x) x@issuer, "")
  ui <- unique(iss)
  mk <- function(big) {
    tot <- setNames(rep(0, length(ui)), ui)
    tot[names(big)] <- big
    rest <- setdiff(ui, names(big))
    tot[rest] <- (1 - sum(big)) / length(rest)
    as.numeric(tot[iss] / as.numeric(table(iss)[iss]))
  }
  # issuers at exactly single + 1e-10 are not "above"
  w1 <- mk(setNames(rep(0.05 + 1e-10, 3), ui[1:3]))
  w1 <- w1 / sum(w1)
  expect_true(is_satisfied(Ucits51040(), w1, a))
  expect_match(plot_allocation(w1, a, ucits = Ucits51040())$labels$subtitle,
               "above 5%: 0.0% of")
  # issuers clearly above: subtitle equals the aggregate that is_satisfied() tests
  w2 <- mk(setNames(c(0.10, 0.08), ui[1:2]))
  tot <- tapply(w2, iss, sum)
  agg <- sum(tot[tot > 0.05 + 1e-8])
  expect_match(plot_allocation(w2, a, ucits = Ucits51040())$labels$subtitle,
               sprintf("%.1f%%", 100 * agg), fixed = TRUE)
})

test_that("plot_compliance suffixes only repeated constraint classes", {
  skip_if_not_installed("ggplot2")
  mk <- function(cons) backtest(sim_returns[, 1:12],
    Strategy("c", function(r, a) rep(1 / ncol(r), ncol(r)), constraints = cons,
             rebalance_every = 13), window = 52)
  lv <- function(r) levels(plot_compliance(r)$data$label)
  expect_setequal(lv(mk(list(LongOnly(), BoxConstraint(0, 0.5)))),
                  c("LongOnly", "BoxConstraint"))
  expect_setequal(lv(mk(list(LongOnly(), BoxConstraint(0, 0.5), BoxConstraint(0, 0.4)))),
                  c("LongOnly", "BoxConstraint #1", "BoxConstraint #2"))
})

test_that("plots give an informative error without ggplot2", {
  local_mocked_bindings(requireNamespace = function(...) FALSE, .package = "base")
  expect_error(plot_drawdown(ew_result()), "ggplot2")
})
