dummy_assets <- function(n) lapply(seq_len(n), function(i) Asset(paste0("A", i)))

test_that("min_variance on diagonal sigma gives inverse-variance weights", {
  v <- c(0.04, 0.09, 0.01, 0.16)
  w <- optimise_weights(rep(0, 4), diag(v), list(LongOnly(), FullInvestment()))
  expect_equal(as.numeric(w), (1 / v) / sum(1 / v), tolerance = 1e-8)
})

test_that("random problems satisfy every constraint (200 seeds)", {
  iters <- integer(0)
  demoted <- box_bound <- 0L
  for (seed in 1:200) {
    set.seed(seed)
    n <- sample(12:40, 1); t_obs <- sample(30:200, 1)
    x <- matrix(rnorm(t_obs * n, 0.005, 0.05), t_obs, n)
    sigma <- cov_estimate(x, "ledoit_wolf")
    cons <- list(LongOnly(), FullInvestment(), BoxConstraint(0, 0.08),
                 GroupCap(rep_len(c("a", "b", "c"), n), 0.5), Ucits51040())
    mu <- colMeans(x) * 10
    if (n < 16) {  # 5/10/40 needs N >= 16 assets: 0.4 + 0.05 * (N - 4) >= 1
      expect_error(optimise_weights(mu, sigma, cons, "mean_variance"), "infeasible")
      next
    }
    if (n == 16) {  # with a 0.08 box, 5/10/40 needs N >= 17 (0.4 + 0.05 * (N - 5))
      expect_error(optimise_weights(mu, sigma, cons, "mean_variance"), "Ucits51040")
      next
    }
    w <- optimise_weights(mu, sigma, cons, objective = "mean_variance",
                          risk_aversion = 1)
    a <- dummy_assets(n)
    for (cn in cons) {
      r <- is_satisfied(cn, w, a)
      expect_true(as.logical(r), info = paste(seed, class(cn)))
    }
    expect_equal(sum(w), 1, tolerance = 1e-8)
    it <- attr(w, "iterations")
    iters <- c(iters, it)
    expect_lte(it, n + 1)
    if (it > 1) demoted <- demoted + 1L
    if (any(w > 0.08 - 1e-8)) box_bound <- box_bound + 1L
  }
  cat("\n200-seed test: feasible seeds =", length(iters),
      "| demotion binds =", demoted, "| box binds =", box_bound, "\n")
  expect_gte(demoted, 1)
  expect_gte(box_bound, 1)
  # minimum counts: half of the observed 161 of 161 feasible seeds
  expect_gte(demoted, 80L)
  expect_gte(box_bound, 80L)
})

test_that("UCITS is enforced on issuer totals (20 assets, 2-3 per issuer)", {
  n <- 20
  # 17 issuers (5/10/40 needs >= 16): I1 has 3 assets, I2 has 2, the rest 1 each
  issuer <- paste0("I", c(1, 1, 1, 2, 2, 3:17))
  a <- lapply(seq_len(n), function(i) Asset(paste0("A", i), "equity", issuer[i]))
  set.seed(11)
  x <- matrix(rnorm(120 * n, 0.005, 0.04), 120, n)
  sigma <- cov_estimate(x, "ledoit_wolf")
  cons <- list(LongOnly(), FullInvestment(), Ucits51040())
  for (obj in c("min_variance", "mean_variance")) {
    mu <- colMeans(x) * 10; mu[1:5] <- mu[1:5] + 0.05  # tempt the shared issuers
    w <- optimise_weights(mu, sigma, cons, obj, assets = a)
    for (cn in cons) expect_true(as.logical(is_satisfied(cn, w, a)))
    iss <- tapply(w, issuer, sum)
    expect_lte(max(iss), 0.10 + 1e-8)
    expect_lte(sum(iss[iss > 0.05 + 1e-8]), 0.40 + 1e-8)
  }
  # two same-issuer assets at 6% each (12% of one issuer) fail
  w6 <- c(0.06, 0.06, rep(0.88 / 18, 18))
  a2 <- c(list(Asset("X1", "equity", "S"), Asset("X2", "equity", "S")),
          lapply(3:20, function(i) Asset(paste0("X", i))))
  expect_false(as.logical(is_satisfied(Ucits51040(), w6, a2)))
  expect_true(as.logical(is_satisfied(Ucits51040(), w6, dummy_assets(20))))
  # assets argument is validated
  expect_error(optimise_weights(colMeans(x), sigma, cons, assets = a[1:5]), "assets")
})

test_that("heuristic failure is an error, never non-compliant weights", {
  # one issuer holds everything: cap 10% cannot reach full investment
  a <- lapply(1:20, function(i) Asset(paste0("A", i), "equity", "same"))
  expect_error(optimise_weights(rep(0, 20), diag(20), list(Ucits51040()), assets = a),
               "issuer cap")
})

test_that("mean_variance responds to mu and risk aversion", {
  sigma <- diag(c(0.04, 0.04, 0.04))
  mu <- c(0.10, 0.05, 0.01)
  cons <- list(LongOnly(), FullInvestment())
  w1 <- optimise_weights(mu, sigma, cons, "mean_variance", risk_aversion = 1)
  w2 <- optimise_weights(mu, sigma, cons, "mean_variance", risk_aversion = 50)
  expect_gt(w1[1], w2[1])
})

test_that("singular sigma gives an informative error", {
  s <- matrix(1, 3, 3)
  expect_error(optimise_weights(rep(0, 3), s), "ledoit_wolf")
})

test_that("infeasible problems name the binding rule", {
  s <- diag(5)
  expect_error(optimise_weights(rep(0, 5), s, list(BoxConstraint(0, 0.1))),
               "BoxConstraint")
  expect_error(optimise_weights(rep(0, 5), s, list(Ucits51040())), "Ucits51040")
  expect_error(optimise_weights(rep(0, 5), s, list(BoxConstraint(0, 0.1))),
               "binding bound.*BoxConstraint")
  expect_error(optimise_weights(rep(0, 4), diag(4),
                                list(GroupCap(c("a", "a", "b", "b"), 0.3))),
               "GroupCap")
})

test_that("input validation", {
  expect_error(optimise_weights(c(1, 2), diag(3)), "N x N")
  expect_error(optimise_weights(c(1, 2), diag(2), list("x")), "Constraint")
})
