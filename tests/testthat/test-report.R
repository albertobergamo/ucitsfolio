test_that("the UCITS issuer guard reports the minimum number of issuers", {
  expect_error(check_ucits_feasible(10, 0.05, 0.10, 0.40), "at least 16")
  expect_error(check_ucits_feasible(10, 0.05, 0.10, 0.40), "10")
  expect_error(check_ucits_feasible(10, 0.05, 0.10, 0.40), "box")
  expect_true(check_ucits_feasible(16, 0.05, 0.10, 0.40))
})

test_that("portfolio_report renders offline on simulated data", {
  skip_on_cran()
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("ggplot2")
  skip_if(!rmarkdown::pandoc_available(), "pandoc not available")
  out <- portfolio_report(rule = "box", output_dir = tempdir(),
                          output_file = "report-box.html")
  expect_true(file.exists(out))
  out2 <- portfolio_report(rule = "ucits", buffer = 0.1, output_dir = tempdir(),
                           output_file = "report-ucits.html")
  expect_true(file.exists(out2))
  out3 <- portfolio_report(rule = "box", buffer = 0.1, output_dir = tempdir(),
                           output_file = "report-box-buffer.html")
  expect_true(file.exists(out3))
  txt <- paste(readLines(out3, warn = FALSE), collapse = "\n")
  expect_match(txt, "Max Sharpe", fixed = TRUE)
  expect_match(txt, "Ledoit-Wolf", fixed = TRUE)
  expect_error(portfolio_report(tickers = 1), "tickers")
})
