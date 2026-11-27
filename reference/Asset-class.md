# Asset class

A single financial instrument.

## Usage

``` r
# S4 method for class 'Asset'
show(object)
```

## Arguments

- object:

  An object.

## Functions

- `show(Asset)`: Print a short summary.

## Slots

- `ticker`:

  Non-empty single string identifying the instrument.

- `asset_class`:

  Single string, e.g. `"equity"` or `"bond"`.

- `issuer`:

  Single string naming the issuer (used for UCITS aggregation).

## Examples

``` r
Asset("AAA", "equity", "Issuer A")
#> Asset: AAA 
#>   Class:  equity 
#>   Issuer: Issuer A 
```
