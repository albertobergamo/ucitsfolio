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

test_that("plots give an informative error without ggplot2", {
  local_mocked_bindings(requireNamespace = function(...) FALSE, .package = "base")
  expect_error(plot_drawdown(ew_result()), "ggplot2")
})
