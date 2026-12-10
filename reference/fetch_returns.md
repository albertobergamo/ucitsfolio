# Download prices and compute returns

Downloads adjusted prices with
[`tidyquant::tq_get()`](https://business-science.github.io/tidyquant/reference/tq_get.html)
(Yahoo Finance) and converts them with
[`returns_from_prices()`](https://albertobergamo.github.io/ucitsfolio/reference/returns_from_prices.md).
Requires an internet connection and the tidyquant package.

## Usage

``` r
fetch_returns(
  tickers,
  from,
  to = Sys.Date(),
  period = c("weekly", "monthly", "daily")
)
```

## Arguments

- tickers:

  Character vector of ticker symbols.

- from, to:

  Start and end date (anything
  [`as.Date()`](https://rdrr.io/r/base/as.Date.html) accepts).

- period:

  `"weekly"`, `"monthly"` or `"daily"`.

## Value

A T x N matrix of simple returns, see
[`returns_from_prices()`](https://albertobergamo.github.io/ucitsfolio/reference/returns_from_prices.md).

## See also

[`portfolio_report()`](https://albertobergamo.github.io/ucitsfolio/reference/portfolio_report.md)

## Examples

``` r
if (interactive() && requireNamespace("tidyquant", quietly = TRUE)) {
r <- fetch_returns(c("AAPL", "MSFT", "JPM", "XOM"), from = "2020-01-01")
dim(r)
}
```
