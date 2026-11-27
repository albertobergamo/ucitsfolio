# Strategy class

Strategy class

## Usage

``` r
# S4 method for class 'Strategy'
show(object)
```

## Arguments

- object:

  An object.

## Functions

- `show(Strategy)`: Print a short summary.

## Slots

- `name`:

  Strategy name (single string).

- `optimiser`:

  Function computing weights.

- `constraints`:

  List of
  [Constraint](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  objects the strategy must respect;
  [`backtest()`](https://albertobergamo.github.io/ucitsfolio/reference/backtest.md)
  logs compliance against them.

- `rebalance_every`:

  Rebalance period in rows of the return matrix (positive integer).

## Examples

``` r
Strategy("equal weight", function(n) rep(1 / n, n),
         constraints = list(LongOnly()), rebalance_every = 21)
#> Strategy: equal weight 
#>   Rebalance every: 21 rows
#>   Constraints: 1 
```
