# Portfolio class

Assets with weights. Weights must be finite, match the number of assets
and sum to 1 (tolerance 1e-8).

## Usage

``` r
# S4 method for class 'Portfolio'
show(object)
```

## Arguments

- object:

  An object.

## Functions

- `show(Portfolio)`: Print a short summary.

## Slots

- `assets`:

  List of
  [Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  objects (at least two).

- `weights`:

  Numeric vector, one weight per asset.

## Examples

``` r
Portfolio(list(Asset("A"), Asset("B")), c(0.6, 0.4))
#> Portfolio: 2 assets
#>   A            60.00%
#>   B            40.00%
```
