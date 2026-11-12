mk_assets <- function(n) lapply(seq_len(n), function(i) Asset(paste0("T", i)))

test_that("valid Portfolio is created", {
  p <- Portfolio(mk_assets(2), c(0.6, 0.4))
  expect_s4_class(p, "Portfolio")
  expect_output(show(p), "Portfolio")
  expect_output(show(Asset("X")), "Asset")
})

test_that("invalid Portfolio is rejected", {
  a <- mk_assets(3)
  expect_error(Portfolio(a, c(0.5, 0.5)), "length")
  expect_error(Portfolio(a, c(0.5, 0.5, 0.5)), "sum to 1")
  expect_error(Portfolio(a, c(0.5, NA, 0.5)), "finite")
  expect_error(Portfolio(a, c(0.5, Inf, -0.5)), "finite")
  expect_error(Portfolio(a[1], 1), "at least 2")
  expect_error(Portfolio(list(1, 2), c(0.5, 0.5)), "Asset objects")
  expect_s4_class(Portfolio(a, c(0.5, 0.5, 0 + 1e-10)), "Portfolio")
})

test_that("Asset and Strategy validate", {
  expect_error(Asset(""), "ticker")
  expect_error(Asset("A", asset_class = c("a", "b")), "asset_class")
  s <- Strategy("ew", function(n) rep(1 / n, n), list(LongOnly()), 5)
  expect_s4_class(s, "Strategy")
  expect_equal(s@rebalance_every, 5)
  expect_length(s@constraints, 1)
  expect_output(show(s), "Strategy")
  expect_error(Strategy("ew", function(n) n, rebalance_every = 0), "rebalance_every")
  expect_error(Strategy("ew", function(n) n, rebalance_every = 2.5), "rebalance_every")
  expect_error(Strategy("ew", function(n) n, constraints = list("x")), "Constraint")
  expect_error(Strategy("", function(n) n), "name")
})
