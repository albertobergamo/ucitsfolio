# Plot drawdown

Underwater plot of the net returns of a backtest: the percentage decline
of wealth from its running maximum (starting wealth 1). Requires
ggplot2.

## Usage

``` r
plot_drawdown(x)
```

## Arguments

- x:

  A
  [BacktestResult](https://albertobergamo.github.io/ucitsfolio/reference/BacktestResult-class.md),
  or a list of them (overlaid by strategy).

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
                 rebalance_every = 13)
  plot_drawdown(backtest(sim_returns[, 1:12], st, window = 52))
}
```
