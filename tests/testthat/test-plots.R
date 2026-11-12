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

test_that("plot_frontier points are feasible and ordered", {
  skip_if_not_installed("ggplot2")
  x <- sim_returns[, 1:20]
  cons <- list(LongOnly(), BoxConstraint(0, 0.25))
  p <- plot_frontier(colMeans(x), cov_estimate(x, "ledoit_wolf"), cons,
                     assets = unname(sim_assets[1:20]), n_points = 10)
  expect_s3_class(p, "ggplot")
  expect_no_error(ggplot2::ggplot_build(p))
  fr <- p$data
  expect_gt(nrow(fr), 2)
  expect_false(is.unsorted(fr$vol))
  expect_error(plot_frontier(colMeans(x), cov_estimate(x), cons, n_points = 2),
               "n_points")
})

test_that("plots give an informative error without ggplot2", {
  local_mocked_bindings(requireNamespace = function(...) FALSE, .package = "base")
  expect_error(plot_drawdown(ew_result()), "ggplot2")
})
