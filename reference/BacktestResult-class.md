# BacktestResult class

Output of
[`backtest()`](https://albertobergamo.github.io/ucitsfolio/reference/backtest.md).

## Usage

``` r
# S4 method for class 'BacktestResult'
show(object)

# S4 method for class 'BacktestResult'
summary(object, periods_per_year = 252, rf = 0, ...)
```

## Arguments

- object:

  A BacktestResult.

- periods_per_year:

  Periods per year, e.g. 252 for daily data.

- rf:

  Annual risk-free rate.

- ...:

  Unused.

## Functions

- `show(BacktestResult)`: Print a short summary.

- `summary(BacktestResult)`: Performance metrics as a named numeric
  vector: `ann_return` (geometric), `ann_vol`, `sharpe`
  (`(ann_return - rf) / ann_vol`), `max_drawdown` (negative fraction),
  `mean_turnover` (per period, includes the first trade), `var_95`,
  `cvar_95`, `var_99`, `cvar_99` and `n_drift_breaches` (number of
  post-drift compliance-log rows that are not satisfied).

## Slots

- `weights`:

  Matrix (rows = backtested periods, columns = assets) of the weights
  held during each period, i.e. after any rebalance.

- `returns`:

  Net portfolio returns (after costs), one per period.

- `gross_returns`:

  Portfolio returns before costs.

- `turnover`:

  Per-period turnover `sum(abs(target - drifted))`; 0 when not
  rebalancing. The first trade is made from cash, so its turnover is 1
  for a long-only fully invested portfolio.

- `compliance`:

  data.frame with columns `step`, `index`, `stage` (`"rebalance"` for
  target weights, `"drift"` for weights at the end of each period after
  drift), `constraint`, `satisfied`, `n_violations`.

- `index`:

  Row labels (rownames of the returns, or row numbers).

- `cost_bps`:

  Transaction cost in basis points per unit of turnover.

- `strategy_name`:

  Name of the strategy.

## Examples

``` r
set.seed(1)
x <- matrix(rnorm(80 * 3, 0.001, 0.01), 80, 3)
st <- Strategy("ew", function(returns, assets) rep(1 / ncol(returns), ncol(returns)),
                rebalance_every = 10)
res <- backtest(x, st, window = 20)
res
#> BacktestResult: ew 
#>   Periods: 60 | assets: 3 | cost: 0 bps
#>   Compliance log rows: 0 
```
