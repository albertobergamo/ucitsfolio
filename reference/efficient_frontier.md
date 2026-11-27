# Constrained efficient frontier

Traces the frontier by solving
[`optimise_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/optimise_weights.md)
with the mean-variance objective over a log grid of risk-aversion
coefficients (`g0 * 10^seq(-2, 3, length.out = n_points)`,
`g0 = max(abs(mu)) / mean(diag(sigma))`), so every point satisfies
`constraints`. Failed solves are dropped. Two exact points are added:
the minimum-variance and the maximum-Sharpe portfolio (with risk-free
rate `rf`; omitted when undefined, e.g. when no asset has `mu > rf`).
Points are sorted by volatility and grid points whose return lies below
the running maximum (the inefficient branch) are removed; the two exact
points are always kept.

## Usage

``` r
efficient_frontier(
  mu,
  sigma,
  constraints = list(),
  assets = NULL,
  n_points = 40,
  rf = 0
)
```

## Arguments

- mu:

  Numeric vector of expected returns (length N).

- sigma:

  N x N covariance matrix (see
  [`cov_estimate()`](https://albertobergamo.github.io/ucitsfolio/reference/cov_estimate.md)).

- constraints:

  A list of
  [Constraint](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  objects.

- assets:

  List of
  [Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  objects, one per element of `mu`, whose `issuer` fields define the
  issuers for UCITS. Default `NULL`: every asset is its own issuer.

- n_points:

  Number of risk-aversion values on the grid (at least 2).

- rf:

  Single finite risk-free rate per period, in the same units as `mu`
  (`"max_sharpe"` only; default 0).

## Value

A data frame of class `c("efficient_frontier", "data.frame")` in
per-period units with columns `ret`, `vol`, `sharpe = (ret - rf) / vol`
and `kind` (`"frontier"`, `"min_variance"` or `"max_sharpe"`).
Attributes: `"weights"` (matrix, one row per data row, columns named by
ticker), `"assets"` (data frame with `ticker`, `ret`, `vol`) and `"rf"`.

## See also

[`plot_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_frontier.md)

## Examples

``` r
x <- sim_returns[, 1:20]
fr <- efficient_frontier(colMeans(x), cov_estimate(x, "ledoit_wolf"),
                         list(LongOnly(), BoxConstraint(0, 0.25)),
                         assets = unname(sim_assets[1:20]), n_points = 15)
head(fr)
#>            ret         vol    sharpe         kind
#> 1 0.0009165753 0.006274198 0.1460864 min_variance
#> 2 0.0009243495 0.006274358 0.1473218     frontier
#> 3 0.0009342682 0.006275024 0.1488868     frontier
#> 4 0.0009545548 0.006278094 0.1520453     frontier
#> 5 0.0009991284 0.006293580 0.1587536     frontier
#> 6 0.0010670458 0.006339974 0.1683044     frontier
```
