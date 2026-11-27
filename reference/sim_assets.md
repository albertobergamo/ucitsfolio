# Simulated asset universe

A named list of 32
[Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
objects matching the columns of
[sim_returns](https://albertobergamo.github.io/ucitsfolio/reference/sim_returns.md):
16 equities, 10 bonds and 6 commodities over 24 issuers. Eight issuers
hold two assets (an equity and a bond), the others one.

## Usage

``` r
sim_assets
```

## Format

A list of 32
[Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
objects named by ticker.

## Source

Simulated, see `data-raw/simulate.R`.

## Examples

``` r
length(sim_assets)
#> [1] 32
table(vapply(sim_assets, function(a) a@asset_class, ""))
#> 
#>      bond commodity    equity 
#>        10         6        16 
length(unique(vapply(sim_assets, function(a) a@issuer, "")))
#> [1] 24
```
