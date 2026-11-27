# Create a Strategy

Create a Strategy

## Usage

``` r
Strategy(name, optimiser, constraints = list(), rebalance_every = 21)
```

## Arguments

- name:

  Strategy name.

- optimiser:

  Function computing weights.

- constraints:

  List of
  [Constraint](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  objects (default none).

- rebalance_every:

  Rebalance every this many rows (positive integer, default 21).

## Value

A
[Strategy](https://albertobergamo.github.io/ucitsfolio/reference/Strategy-class.md)
object.

## Examples

``` r
Strategy("equal weight", function(n) rep(1 / n, n),
         constraints = list(LongOnly()), rebalance_every = 21)
#> Strategy: equal weight 
#>   Rebalance every: 21 rows
#>   Constraints: 1 
```
