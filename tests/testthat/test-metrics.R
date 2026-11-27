test_that("historical VaR is the type-1 order statistic, also when n * p is a near-integer double", {
  r <- -(1:100) / 100
  expect_identical(var_historical(r, 0.95), 0.96)
  expect_identical(var_historical(r, 0.93), 0.94)
  r600 <- -(1:600) / 600
  expect_identical(var_historical(r600, 0.915), 550 / 600)
  r750 <- -(1:750) / 750
  expect_identical(var_historical(r750, 0.916), 688 / 750)
  expect_identical(var_historical(c(0.01, -0.02), 0.99), 0.02)
  expect_null(names(var_historical(c(a = -0.01, b = 0.02), 0.5)))
})

test_that("historical CVaR is minus the mean of the returns at or below the VaR quantile", {
  r <- -(1:100) / 100
  expect_identical(cvar_historical(r, 0.93), -mean(r[r <= -0.94]))
  expect_gte(cvar_historical(r, 0.95), var_historical(r, 0.95))
})
