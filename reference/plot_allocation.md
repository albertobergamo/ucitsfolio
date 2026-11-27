# Plot a weight allocation

Horizontal bars of one weight vector, sorted by weight and labelled with
one-decimal percentages. Weights below `min_weight` are dropped. With
`ucits`, the bars are issuer totals: issuers above `ucits@single` get a
distinct fill, dashed vertical lines mark `ucits@single` and
`ucits@max`, and the subtitle reports the summed weight of the issuers
above `single` against `ucits@aggregate`. Requires ggplot2.

## Usage

``` r
plot_allocation(weights, assets = NULL, ucits = NULL, min_weight = 1e-04)
```

## Arguments

- weights:

  Numeric weight vector.

- assets:

  Optional list of
  [Asset](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  objects, one per weight (labels are their tickers); otherwise
  `names(weights)` is used.

- ucits:

  Optional
  [Ucits51040](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  object; requires `assets`.

- min_weight:

  Weights (or issuer totals) below this are not drawn.

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  w <- rep(1 / 32, 32)
  plot_allocation(w, unname(sim_assets))
  plot_allocation(w, unname(sim_assets), ucits = Ucits51040())
}
```
