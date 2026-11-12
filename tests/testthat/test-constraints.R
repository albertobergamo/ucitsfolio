mk <- function(n, issuer = NULL) {
  lapply(seq_len(n), function(i)
    Asset(paste0("T", i), "equity", if (is.null(issuer)) paste0("I", i) else issuer[i]))
}
viol <- function(x) attr(x, "violations")

test_that("LongOnly", {
  a <- mk(2)
  expect_true(is_satisfied(LongOnly(), c(0.5, 0.5), a))
  r <- is_satisfied(LongOnly(), c(1.2, -0.2), a)
  expect_false(as.logical(r))
  expect_equal(viol(r)$asset, "T2")
  expect_named(viol(r), c("rule", "asset", "value", "limit"))
})

test_that("FullInvestment", {
  a <- mk(2)
  expect_true(is_satisfied(FullInvestment(), c(0.5, 0.5), a))
  r <- is_satisfied(FullInvestment(), c(0.5, 0.4), a)
  expect_false(as.logical(r))
  expect_equal(viol(r)$value, 0.9)
})

test_that("BoxConstraint", {
  a <- mk(3)
  expect_true(is_satisfied(BoxConstraint(0.1, 0.5), c(0.3, 0.3, 0.4), a))
  r <- is_satisfied(BoxConstraint(0.1, 0.5), c(0.05, 0.4, 0.55), a)
  expect_false(as.logical(r))
  expect_setequal(viol(r)$rule, c("box_lower", "box_upper"))
  expect_true(is_satisfied(BoxConstraint(c(0, 0, 0), c(1, 1, 1)), c(1, 0, 0), a))
  expect_error(BoxConstraint(1, 0), "lower")
  expect_error(is_satisfied(BoxConstraint(c(0, 0), c(1, 1)), c(1, 0, 0), a),
               "length")
})

test_that("GroupCap", {
  a <- mk(3)
  gc <- GroupCap(c("x", "x", "y"), 0.6)
  expect_true(is_satisfied(gc, c(0.3, 0.3, 0.4), a))
  r <- is_satisfied(gc, c(0.4, 0.3, 0.3), a)
  expect_false(as.logical(r))
  expect_equal(viol(r)$asset, "x")
})

test_that("input errors", {
  expect_error(is_satisfied(LongOnly(), c(1, 0), mk(3)), "same length")
  expect_error(is_satisfied(LongOnly(), c(NA, 1), mk(2)), "finite")
})

# 5/10/40 rule -------------------------------------------------------------
ucits_case <- function(big, n_big) {
  rest <- 1 - big * n_big
  n_small <- ceiling(rest / 0.05 - 1e-9)
  w <- c(rep(big, n_big), rep(rest / n_small, n_small))
  list(w = w, a = mk(length(w)))
}

test_that("UCITS: four positions at exactly 10% comply", {
  k <- ucits_case(0.10, 4)
  expect_true(is_satisfied(Ucits51040(), k$w, k$a))
})

test_that("UCITS: five positions at 9% breach the 40% rule", {
  k <- ucits_case(0.09, 5)
  r <- is_satisfied(Ucits51040(), k$w, k$a)
  expect_false(as.logical(r))
  expect_equal(viol(r)$rule, "ucits_aggregate")
  expect_equal(viol(r)$value, 0.45)
})

test_that("UCITS: one position at 10.01% breaches the max", {
  w <- c(0.1001, rep((1 - 0.1001) / 18, 18))
  r <- is_satisfied(Ucits51040(), w, mk(19))
  expect_false(as.logical(r))
  expect_true("ucits_max" %in% viol(r)$rule)
})

test_that("UCITS aggregates by issuer", {
  # two 5% tickers of one issuer = 10% (ok); three = 15% (breach)
  w <- c(rep(0.05, 2), rep(0.9 / 18, 18))
  expect_true(is_satisfied(Ucits51040(), w, mk(20, c("A", "A", paste0("S", 1:18)))))
  w3 <- c(rep(0.05, 3), rep(0.85 / 17, 17))
  r <- is_satisfied(Ucits51040(), w3, mk(20, c("A", "A", "A", paste0("S", 1:17))))
  expect_false(as.logical(r))
})

test_that("Ucits51040 validity", {
  expect_error(Ucits51040(single = 0.2, max = 0.1), "single")
})

test_that("Ucits51040 rejects negative weights", {
  w <- c(1.1, -0.1)
  expect_error(is_satisfied(Ucits51040(), w, mk(2)), "long-only")
})
