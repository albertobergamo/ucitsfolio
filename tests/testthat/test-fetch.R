synth_prices <- function() {
  d <- seq(as.Date("2024-01-01"), by = "day", length.out = 70)
  d <- d[!format(d, "%u") %in% c("6", "7")]
  mk <- function(s, p0, g) data.frame(symbol = s, date = d,
                                      adjusted = p0 * cumprod(rep(1 + g, length(d))))
  rbind(mk("B", 50, 0.002), mk("A", 100, 0.001))
}

test_that("returns_from_prices computes weekly and monthly simple returns", {
  p <- synth_prices()
  expect_message(w <- returns_from_prices(p, "weekly"), "0 of .* rows dropped")
  expect_equal(colnames(w), c("B", "A"))  # order of first appearance
  expect_true(all(grepl("^\\d{4}-\\d{2}-\\d{2}$", rownames(w))))
  # constant growth: each week is 5 trading days of growth (last obs of the week)
  expect_equal(unname(w[2, "A"]), 1.001^5 - 1, tolerance = 1e-10)
  expect_equal(unname(w[2, "B"]), 1.002^5 - 1, tolerance = 1e-10)
  expect_equal(rownames(w)[1], "2024-01-12")
  m <- suppressMessages(returns_from_prices(p, "monthly"))
  expect_equal(nrow(m), 2)
  expect_equal(rownames(m)[1], "2024-02-29")
  expect_equal(unname(m[1, "A"]), 1.001^21 - 1, tolerance = 1e-10)
})

test_that("returns_from_prices drops incomplete rows and reports them", {
  p <- synth_prices()
  p <- p[!(p$symbol == "A" & p$date < as.Date("2024-01-15")), ]
  expect_message(r <- returns_from_prices(p, "weekly"), "[1-9] of .* rows dropped")
  expect_false(anyNA(r))
  expect_error(returns_from_prices(p[, 1:2]), "columns")
})

test_that("fetch_returns validates its input without network", {
  expect_error(fetch_returns(1:3, from = "2020-01-01"), "character")
  expect_error(fetch_returns(c("A", "A"), from = "2020-01-01"), "distinct")
})
