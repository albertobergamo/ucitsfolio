# Plot growth of 1

Wealth `cumprod(1 + returns)` of the net returns of a backtest, one line
per strategy. Requires ggplot2.

## Usage

``` r
plot_performance(x, log_scale = FALSE)
```

## Arguments

- x:

  A
  [BacktestResult](https://albertobergamo.github.io/ucitsfolio/reference/BacktestResult-class.md),
  or a list of them.

- log_scale:

  Use a log10 y axis.

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
                 rebalance_every = 13)
  plot_performance(backtest(sim_returns[, 1:12], st, window = 52))
}
```
