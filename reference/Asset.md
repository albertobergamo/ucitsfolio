# Create an Asset

Create an Asset

## Usage

``` r
Asset(ticker, asset_class = "equity", issuer = ticker)
```

## Arguments

- ticker:

  Ticker symbol.

- asset_class:

  Asset class label.

- issuer:

  Issuer name. Defaults to the ticker.

## Value

An
[Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
object.

## Examples

``` r
Asset("AAA", "equity", "Issuer A")
#> Asset: AAA 
#>   Class:  equity 
#>   Issuer: Issuer A 
```
