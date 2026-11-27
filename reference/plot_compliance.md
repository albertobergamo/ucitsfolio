# Plot constraint compliance over a backtest

Tiles over time (x) by constraint (y) showing whether the drifted
weights at the end of each period satisfied the constraint; a rug on the
x axis marks the rebalance steps. The subtitle counts breached
period-constraint pairs at rebalance and after drift. Requires ggplot2.

## Usage

``` r
plot_compliance(x)
```

## Arguments

- x:

  A single
  [BacktestResult](https://albertobergamo.github.io/ucitsfolio/reference/BacktestResult-class.md)
  of a strategy with constraints.

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  st <- Strategy("equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
                 constraints = list(LongOnly(), BoxConstraint(0, 0.2)),
                 rebalance_every = 13)
  plot_compliance(backtest(sim_returns[, 1:12], st, window = 52))
}
```
