# Check whether weights satisfy a constraint

Check whether weights satisfy a constraint

## Usage

``` r
is_satisfied(constraint, weights, assets)

# S4 method for class 'LongOnly'
is_satisfied(constraint, weights, assets)

# S4 method for class 'FullInvestment'
is_satisfied(constraint, weights, assets)

# S4 method for class 'BoxConstraint'
is_satisfied(constraint, weights, assets)

# S4 method for class 'GroupCap'
is_satisfied(constraint, weights, assets)

# S4 method for class 'Ucits51040'
is_satisfied(constraint, weights, assets)
```

## Arguments

- constraint:

  A
  [Constraint](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  object.

- weights:

  Numeric weight vector, one per asset.

- assets:

  List of
  [Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  objects, same order as `weights`.

## Value

`TRUE` or `FALSE`, with attribute `"violations"`: a data.frame with
columns `rule`, `asset`, `value`, `limit` (zero rows if satisfied).

## Examples

``` r
assets <- list(Asset("A"), Asset("B"))
is_satisfied(LongOnly(), c(0.5, 0.5), assets)
#> [1] TRUE
#> attr(,"violations")
#> [1] rule  asset value limit
#> <0 rows> (or 0-length row.names)
attr(is_satisfied(LongOnly(), c(1.2, -0.2), assets), "violations")
#>        rule asset value limit
#> 1 long_only     B  -0.2     0
```
