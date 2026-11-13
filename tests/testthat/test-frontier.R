test_that("frontier under Box is ordered, with exact min-variance and max-Sharpe", {
  x <- sim_returns[, 1:20]
  sg <- cov_estimate(x, "ledoit_wolf")
  fr <- efficient_frontier(colMeans(x), sg, list(LongOnly(), BoxConstraint(0, 0.25)),
                           unname(sim_assets[1:20]))
  expect_s3_class(fr, "efficient_frontier")
  expect_false(is.unsorted(fr$ret)); expect_false(is.unsorted(fr$vol))
  expect_equal(sum(fr$kind == "min_variance"), 1)
  expect_equal(fr$vol[fr$kind == "min_variance"], min(fr$vol), tolerance = 1e-8)
  expect_equal(fr$sharpe[fr$kind == "max_sharpe"], max(fr$sharpe), tolerance = 1e-6)
  expect_equal(dim(attr(fr, "weights")), c(nrow(fr), 20))
  expect_equal(colnames(attr(fr, "weights")), names(sim_assets)[1:20])
  expect_equal(attr(fr, "rf"), 0)
})

test_that("Ucits frontier rows are fully compliant", {
  x <- sim_returns
  a <- unname(sim_assets)
  cons <- list(LongOnly(), Ucits51040())
  fr <- efficient_frontier(colMeans(x), cov_estimate(x, "ledoit_wolf"), cons, a,
                           n_points = 12)
  W <- attr(fr, "weights")
  for (i in seq_len(nrow(W))) {
    expect_equal(sum(W[i, ]), 1, tolerance = 1e-8)
    for (cn in c(cons, list(FullInvestment())))
      expect_true(as.logical(is_satisfied(cn, W[i, ], a)))
  }
})

test_that("all mu below rf gives a frontier without a max_sharpe row", {
  x <- sim_returns[, 1:12]
  mu <- colMeans(x)
  fr <- efficient_frontier(mu, cov_estimate(x, "ledoit_wolf"), list(LongOnly()),
                           n_points = 10, rf = max(mu) + 0.01)
  expect_gt(nrow(fr), 0)
  expect_false("max_sharpe" %in% fr$kind)
  expect_true("min_variance" %in% fr$kind)
})

test_that("infeasible constraints and bad input give clear errors", {
  x <- sim_returns[, 1:10]
  expect_error(efficient_frontier(colMeans(x), cov_estimate(x, "ledoit_wolf"),
                                  list(LongOnly(), BoxConstraint(0, 0.05))),
               "no feasible")
  expect_error(efficient_frontier(colMeans(x), cov_estimate(x, "ledoit_wolf"),
                                  n_points = 1), "n_points")
})
