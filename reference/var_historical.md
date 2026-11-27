# Historical Value-at-Risk and Conditional VaR

`var_historical()` is minus the empirical `(1 - level)` quantile of the
returns (type 1, no interpolation): with `x_(1) <= ... <= x_(n)` the
sorted returns and `p = round(1 - level, 12)`, it is `-x_(k)` with
`k = max(1, ceiling(n * p - 1e-9))`, computed explicitly because
`stats::quantile(type = 1)` can return `x_(k + 1)` when the
floating-point product `n * p` lies just above an integer (for example
`n = 100`, `level = 0.93`). `cvar_historical()` is minus the mean of the
returns at or below `x_(k)`. Both are reported as positive losses.

## Usage

``` r
var_historical(returns, level = 0.95)

cvar_historical(returns, level = 0.95)
```

## Arguments

- returns:

  Numeric vector of returns.

- level:

  Confidence level, e.g. 0.95.

## Value

A single number.

## Examples

``` r
r <- -(1:100) / 100
var_historical(r, 0.95)
#> [1] 0.96
cvar_historical(r, 0.95)
#> [1] 0.98
```
