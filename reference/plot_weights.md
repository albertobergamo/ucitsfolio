# Plot weights over time

Stacked area chart of the weights held during a backtest. The `top_n`
assets with the highest average weight are shown individually, the rest
are pooled as "Other". Requires ggplot2.

## Usage

``` r
plot_weights(x, top_n = 8)
```

## Arguments

- x:

  A
  [BacktestResult](https://albertobergamo.github.io/ucitsfolio/reference/BacktestResult-class.md),
  or a list of them (one facet each).

- top_n:

  Number of assets shown individually (1 to 9).

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
                 rebalance_every = 13)
  res <- backtest(sim_returns[, 1:12], st, window = 52)
  plot_weights(res, top_n = 5)
}
```
