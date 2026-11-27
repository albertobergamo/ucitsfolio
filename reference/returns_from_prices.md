# Simple returns from a price table

Converts long-format adjusted prices into a matrix of simple returns.
For each symbol the last observation of each period (ISO week, calendar
month or day) is kept and returns are computed between consecutive
periods. Rows with a missing return for any symbol are dropped (a
message reports how many).

## Usage

``` r
returns_from_prices(prices, period = c("weekly", "monthly", "daily"))
```

## Arguments

- prices:

  A data frame with columns `symbol`, `date` (coercible to `Date`) and
  `adjusted` (adjusted price), as returned by
  [`tidyquant::tq_get()`](https://business-science.github.io/tidyquant/reference/tq_get.html).

- period:

  `"weekly"` (ISO weeks), `"monthly"` or `"daily"`.

## Value

A T x N numeric matrix of simple returns. Row names are the ISO date
(`YYYY-MM-DD`) of the last observation of each period; columns follow
the order in which the symbols first appear in `prices`.

## See also

[`fetch_returns()`](https://albertobergamo.github.io/ucitsfolio/reference/fetch_returns.md)

## Examples

``` r
d <- seq(as.Date("2024-01-01"), by = "day", length.out = 60)
d <- d[!format(d, "%u") %in% c("6", "7")]
prices <- rbind(
  data.frame(symbol = "A", date = d, adjusted = 100 * cumprod(rep(1.001, length(d)))),
  data.frame(symbol = "B", date = d, adjusted = 50 * cumprod(rep(1.002, length(d)))))
round(head(returns_from_prices(prices, "weekly"), 3), 4)
#> 0 of 8 rows dropped (incomplete).
#>                A    B
#> 2024-01-12 0.005 0.01
#> 2024-01-19 0.005 0.01
#> 2024-01-26 0.005 0.01
```
