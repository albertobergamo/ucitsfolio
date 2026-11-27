# Constrained portfolio optimisation

Solves a quadratic programme with
[`quadprog::solve.QP()`](https://rdrr.io/pkg/quadprog/man/solve.QP.html).
Weights always sum to 1.
[`LongOnly()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md),
[`FullInvestment()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md),
[`BoxConstraint()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
and
[`GroupCap()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
enter the QP directly.
[`Ucits51040()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
is non-convex and is handled by a heuristic that works on **issuer**
sums: the QP has one row per issuer, `sum(w[issuer]) <= cap_k`, with
`cap_k` initially `max`; while the summed weight of issuers above
`single` exceeds `aggregate`, the smallest issuer above `single` is
demoted (its cap set to `single`) and the QP is re-solved. A UCITS
constraint implies long-only. If the demotion loop cannot reach a
compliant solution the function stops with a heuristic-failure error; it
never returns non-compliant weights.

## Usage

``` r
optimise_weights(
  mu,
  sigma,
  constraints = list(),
  objective = c("min_variance", "mean_variance", "max_sharpe"),
  risk_aversion = 1,
  rf = 0,
  assets = NULL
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

- objective:

  `"min_variance"` (minimise `w' Sigma w`), `"mean_variance"` (maximise
  `mu' w - risk_aversion / 2 * w' Sigma w`) or `"max_sharpe"` (maximise
  `(mu - rf)' w / sqrt(w' Sigma w)`).

- risk_aversion:

  Positive risk-aversion coefficient (mean-variance only).

- rf:

  Single finite risk-free rate per period, in the same units as `mu`
  (`"max_sharpe"` only; default 0).

- assets:

  List of
  [Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  objects, one per element of `mu`, whose `issuer` fields define the
  issuers for UCITS. Default `NULL`: every asset is its own issuer.

## Value

Numeric weight vector with attribute `"iterations"` (number of QPs
solved).

## Details

`"max_sharpe"` is solved exactly as a Charnes-Cooper quadratic
programme: with `w = y / sum(y)` it minimises `y' Sigma y` subject to
`(mu - rf)' y = 1`, and each inequality `a' w >= b` becomes the
homogeneous row `(a - b 1)' y >= 0`. The budget row is dropped (it is
restored by the normalisation). It needs at least one asset with
`mu > rf`; add
[`LongOnly()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
to rule out a negative total `sum(y)`. With
[`Ucits51040()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
the demotion loop runs on the normalised weights, so the result is
compliant but not guaranteed globally optimal.

The returned weights are verified against every constraint with
[`is_satisfied()`](https://albertobergamo.github.io/ucitsfolio/reference/is_satisfied.md)
on the real `assets`, so they are compliant, but with UCITS they are
**not guaranteed to be globally optimal**.

## Examples

``` r
set.seed(1)
x <- matrix(rnorm(60 * 20, 0.005, 0.04), 60, 20)
sigma <- cov_estimate(x, "ledoit_wolf")
w <- optimise_weights(colMeans(x), sigma,
                      list(LongOnly(), FullInvestment(), Ucits51040()),
                      objective = "mean_variance", risk_aversion = 5)
round(w, 3)
#>  [1] 0.05 0.05 0.05 0.05 0.10 0.05 0.05 0.00 0.05 0.05 0.00 0.00 0.10 0.05 0.10
#> [16] 0.05 0.00 0.10 0.05 0.05
#> attr(,"iterations")
#> [1] 12

# maximum Sharpe ratio (Charnes-Cooper QP), long-only
ws <- optimise_weights(colMeans(x), sigma, list(LongOnly()),
                       objective = "max_sharpe", rf = 0.001)
round(ws, 3)
#>  [1] 0.114 0.119 0.031 0.010 0.099 0.113 0.072 0.000 0.043 0.037 0.000 0.000
#> [13] 0.068 0.043 0.054 0.119 0.000 0.057 0.010 0.008
#> attr(,"iterations")
#> [1] 1

# shared issuers (17 issuers; 5/10/40 needs at least 16): UCITS applies to
# issuer totals
iss <- paste0("I", c(1, 1, 1, 2, 2, 3:17))
assets <- lapply(1:20, function(i) Asset(paste0("A", i), "equity", iss[i]))
w2 <- optimise_weights(colMeans(x), sigma,
                       list(LongOnly(), Ucits51040()), assets = assets)
round(tapply(w2, vapply(assets, function(a) a@issuer, ""), sum), 3)
#>    I1   I10   I11   I12   I13   I14   I15   I16   I17    I2    I3    I4    I5 
#> 0.100 0.050 0.050 0.050 0.050 0.067 0.050 0.066 0.067 0.100 0.050 0.050 0.050 
#>    I6    I7    I8    I9 
#> 0.050 0.050 0.050 0.050 
```
