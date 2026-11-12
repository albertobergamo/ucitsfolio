ew_fn <- function(returns, assets) rep(1 / ncol(returns), ncol(returns))
ew <- function(every = 1000, cons = list()) Strategy("ew", ew_fn, cons, every)
minvar <- function(every) Strategy("mv", function(returns, assets) {
  optimise_weights(rep(0, ncol(returns)), cov_estimate(returns, "ledoit_wolf"),
                   list(LongOnly(), FullInvestment()))
}, rebalance_every = every)
rand_ret <- function(t, n, seed = 1) {
  set.seed(seed); matrix(rnorm(t * n, 0.001, 0.01), t, n,
                         dimnames = list(NULL, paste0("A", seq_len(n))))
}

test_that("weights at t depend only on rows t-window..t-1", {
  x <- rand_ret(120, 4)
  window <- 30; k <- 5
  res <- backtest(x, minvar(k), window = window)
  i0 <- 4                      # 4th rebalance
  step <- (i0 - 1) * k + 1     # index into backtest rows
  t0 <- window + step          # row in returns
  set.seed(9)
  x2 <- x; x2[t0:120, ] <- x[t0 + sample(0:(120 - t0)), ]  # permute rows t0..T
  expect_false(isTRUE(all.equal(x[t0:120, ], x2[t0:120, ])))
  res2 <- backtest(x2, minvar(k), window = window)
  expect_equal(res@weights[1:step, ], res2@weights[1:step, ])
  expect_false(isTRUE(all.equal(res@weights, res2@weights)))
})

test_that("optimiser receives exactly the trailing window and the assets", {
  seen <- list()
  st <- Strategy("spy", function(returns, assets) {
    seen[[length(seen) + 1]] <<- list(returns = returns, assets = assets)
    rep(1 / ncol(returns), ncol(returns))
  }, rebalance_every = 4)
  x <- rand_ret(20, 3)
  a <- lapply(c("X", "Y", "Z"), Asset)
  backtest(x, st, assets = a, window = 5)
  expect_equal(seen[[1]]$returns, x[1:5, ])
  expect_equal(seen[[2]]$returns, x[5:9, ])
  expect_identical(seen[[1]]$assets, a)
})

test_that("buy-and-hold has zero turnover after the first trade", {
  x <- rand_ret(60, 3)
  res <- backtest(x, ew(1000), window = 10)
  expect_equal(res@turnover[1], 1)
  expect_true(all(res@turnover[-1] == 0))
  # weights drift: they are not constant
  expect_gt(max(abs(res@weights[50, ] - res@weights[1, ])), 0)
  expect_equal(unname(rowSums(res@weights)), rep(1, 50))
})

test_that("rebalancing every period trades back to target and costs reduce returns", {
  x <- rand_ret(60, 3)
  r0 <- backtest(x, ew(1), window = 10)
  r1 <- backtest(x, ew(1), window = 10, cost_bps = 10)
  expect_true(all(r0@turnover[-1] > 0))
  expect_equal(r0@returns - r1@returns, 10 / 1e4 * r0@turnover)
  expect_equal(r1@gross_returns, r0@gross_returns)
})

test_that("a drift breach is detected on a constructed example", {
  x <- cbind(A = rep(0.2, 30), B = rep(0, 30))
  half <- Strategy("half", function(returns, assets) c(0.5, 0.5),
                   list(BoxConstraint(0, 0.55)), 1000)
  res <- backtest(x, half, window = 5)
  cp <- res@compliance
  expect_true(all(cp$satisfied[cp$stage == "rebalance"]))
  d <- cp[cp$stage == "drift", ]
  expect_true(d$satisfied[1])         # 0.5 * 1.2 / 1.1 = 0.545 <= 0.55
  w1 <- 0.5 * 1.2 / 1.1
  expect_equal(unname(res@weights[2, 1]), w1)
  expect_gt(summary(res)[["n_drift_breaches"]], 0)
  expect_false(all(d$satisfied))
})

test_that("VaR and CVaR on a known vector", {
  r <- -(1:100) / 100
  expect_equal(var_historical(r, 0.95), 0.96)
  expect_equal(cvar_historical(r, 0.95), 0.98)
  expect_equal(var_historical(r, 0.99), 1)
  expect_equal(cvar_historical(r, 0.99), 1)
  expect_error(var_historical(r, 1.5), "level")
  expect_error(var_historical(c(r, NA)), "NA")
})

test_that("summary metrics are right on a known path", {
  x <- cbind(A = c(rep(0, 5), 0.1, -0.1, 0.1, -0.1), B = 0)
  st <- Strategy("a", function(returns, assets) c(1, 0), rebalance_every = 1000)
  res <- backtest(x, st, window = 5)
  s <- summary(res, periods_per_year = 4)
  r <- c(0.1, -0.1, 0.1, -0.1)
  expect_equal(s[["ann_return"]], prod(1 + r) - 1)       # 4 periods, ppy 4
  expect_equal(s[["ann_vol"]], sd(r) * 2)
  expect_equal(s[["max_drawdown"]], 0.9801 / 1.1 - 1)  # peak 1.1, trough 0.9801
  expect_equal(s[["mean_turnover"]], 0.25)
  expect_equal(s[["sharpe"]], (prod(1 + r) - 1) / (sd(r) * 2))
})

test_that("end-to-end optimiser-based strategy has no issuer-level breaches", {
  n <- 40; t_obs <- 200
  x <- rand_ret(t_obs, n, seed = 7)
  issuer <- paste0("I", rep(1:20, each = 2))
  a <- lapply(seq_len(n), function(i) Asset(paste0("A", i), "equity", issuer[i]))
  cons <- list(LongOnly(), FullInvestment(), Ucits51040())
  st <- Strategy("lw_minvar_ucits", function(returns, assets) {
    optimise_weights(rep(0, ncol(returns)), cov_estimate(returns, "ledoit_wolf"),
                     cons, objective = "min_variance", assets = assets)
  }, constraints = cons, rebalance_every = 10)
  res <- backtest(x, st, assets = a, window = 60, cost_bps = 5)
  m <- t_obs - 60
  n_reb <- length(seq(1, m, by = 10))
  expect_s4_class(res, "BacktestResult")
  expect_equal(dim(res@weights), c(m, n))
  expect_equal(unname(rowSums(res@weights)), rep(1, m), tolerance = 1e-8)
  cp <- res@compliance
  expect_equal(nrow(cp), 3 * (n_reb + m))
  reb <- cp[cp$stage == "rebalance", ]
  expect_equal(nrow(reb), 3 * n_reb)
  expect_equal(sum(reb$n_violations), 0)          # zero issuer-level breaches
  expect_true(all(reb$satisfied))
  expect_equal(sum(res@turnover > 0), n_reb)
  s <- summary(res)
  expect_length(s, 10)
  expect_true(all(is.finite(s)))
  expect_equal(s[["n_drift_breaches"]], sum(!cp$satisfied[cp$stage == "drift"]))
  expect_output(show(res), "BacktestResult")
  # re-check independently at every rebalance row, under the real assets
  for (i in seq(1, m, by = 10))
    expect_true(as.logical(is_satisfied(Ucits51040(), res@weights[i, ], a)))
})

test_that("input validation", {
  x <- rand_ret(30, 3)
  expect_error(backtest(x, ew(1), window = 40), "window")
  expect_error(Strategy("z", ew_fn, rebalance_every = 0), "rebalance_every")
  expect_error(backtest(x, ew(1), window = 10, cost_bps = -1), "cost_bps")
  x[3, 2] <- NA
  expect_error(backtest(x, ew(1), window = 10), "NA")
  bad <- Strategy("bad", function(returns, assets) c(0.5, 0.2, 0.2), rebalance_every = 1)
  expect_error(backtest(rand_ret(30, 3), bad, window = 10), "sum to 1")
})
