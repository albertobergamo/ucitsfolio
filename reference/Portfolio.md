# Create a Portfolio

Create a Portfolio

## Usage

``` r
Portfolio(assets, weights)
```

## Arguments

- assets:

  List of
  [Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  objects.

- weights:

  Numeric weights summing to 1.

## Value

A
[Portfolio](https://albertobergamo.github.io/ucitsfolio/reference/Portfolio-class.md)
object.

## Examples

``` r
Portfolio(list(Asset("A"), Asset("B")), c(0.6, 0.4))
#> Portfolio: 2 assets
#>   A            60.00%
#>   B            40.00%
```
