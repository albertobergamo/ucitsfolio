# Rolling-window backtest

At each rebalance row `t` the strategy's optimiser is called as
`optimiser(returns[(t - window):(t - 1), , drop = FALSE], assets)`, so
the weights at `t` use only rows `t - window` to `t - 1`. The first
rebalance is at row `window + 1`, then every `strategy@rebalance_every`
rows. Between rebalances weights drift with the (simple) returns. Cost
is `cost_bps / 1e4 * turnover`, subtracted from that period's return.
Drift uses gross returns.

## Usage

``` r
backtest(returns, strategy, assets = NULL, window, cost_bps = 0)
```

## Arguments

- returns:

  T x N numeric matrix of simple returns, no NA.

- strategy:

  A
  [Strategy](https://albertobergamo.github.io/ucitsfolio/reference/Strategy-class.md);
  its `optimiser` is `function(returns, assets)`, its `rebalance_every`
  sets the rebalance period in rows and its `constraints` are used for
  the compliance log.

- assets:

  List of
  [Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  objects, one per column. If `NULL`, assets are built from the column
  names, each its own issuer.

- window:

  Number of past rows used by the optimiser (at least 2).

- cost_bps:

  Cost in basis points of turnover (default 0).

## Value

A
[BacktestResult](https://albertobergamo.github.io/ucitsfolio/reference/BacktestResult-class.md).

## Details

The optimiser must return weights summing to 1 (tolerance 1e-8). Every
constraint in `strategy@constraints` is checked on the real `assets` at
each rebalance (target weights) and after each period's drift; breaches
are logged, not repaired.

## Examples

``` r
set.seed(1)
x <- matrix(rnorm(80 * 3, 0.001, 0.01), 80, 3)
st <- Strategy("ew", function(returns, assets) rep(1 / ncol(returns), ncol(returns)),
                constraints = list(LongOnly(), BoxConstraint(0, 0.4)),
                rebalance_every = 10)
res <- backtest(x, st, window = 20, cost_bps = 5)
summary(res, periods_per_year = 252)
#>       ann_return          ann_vol           sharpe     max_drawdown 
#>       0.10248810       0.08753387       1.17083941      -0.03657978 
#>    mean_turnover           var_95          cvar_95           var_99 
#>       0.01861702       0.01010967       0.01115968       0.01239220 
#>          cvar_99 n_drift_breaches 
#>       0.01239220       0.00000000 
```
