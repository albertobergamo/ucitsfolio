set.seed(42)
x_wide <- matrix(rnorm(20 * 40), 20, 40)

test_that("all methods return symmetric matrices", {
  x <- matrix(rnorm(100 * 6), 100, 6)
  for (m in c("sample", "ledoit_wolf", "rmt_clip")) {
    s <- cov_estimate(x, m)
    attr(s, "eigen_clipped") <- NULL
    expect_equal(dim(s), c(6, 6))
    expect_equal(s, t(s))
  }
})

test_that("shrunk estimators are positive definite when T < N", {
  for (m in c("ledoit_wolf", "rmt_clip")) {
    ev <- eigen(cov_estimate(x_wide, m), symmetric = TRUE)$values
    expect_gt(min(ev), 0)
  }
  expect_lt(min(eigen(cov_estimate(x_wide, "sample"))$values), 1e-10)
})

test_that("rmt_clip keeps sample variances and preserves the eigenvalue sum", {
  s <- cov_estimate(x_wide, "rmt_clip")
  ec <- attr(s, "eigen_clipped")
  expect_length(ec, ncol(x_wide))
  expect_equal(sum(ec), ncol(x_wide), tolerance = 1e-8)  # trace preserved
  expect_true(all(ec > 0))
  expect_equal(unname(diag(s)), unname(diag(stats::cov(x_wide))))
})

test_that("ledoit_wolf shrinks towards identity-scaled target", {
  x <- matrix(rnorm(50 * 5), 50, 5)
  s <- cov_estimate(x, "ledoit_wolf"); s0 <- cov_estimate(x, "sample")
  expect_lt(diff(range(eigen(s)$values)), diff(range(eigen(s0)$values)))
  expect_equal(sum(diag(s)), sum(diag(s0)) * 49 / 50)  # trace preserved (1/T)
})

test_that("input validation", {
  x <- matrix(rnorm(40), 10, 4)
  x[2, 2] <- NA
  expect_error(cov_estimate(x), "NA")
  expect_error(cov_estimate(1:10), "matrix")
  expect_error(cov_estimate(matrix(1, 5, 2), "rmt_clip"), "constant")
})
