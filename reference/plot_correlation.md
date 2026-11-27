# Plot a correlation heatmap

Tiles of the correlation matrix
([`stats::cov2cor()`](https://rdrr.io/r/stats/cor.html) of `sigma`),
with a diverging fill centred on 0. Assets are optionally ordered by
average-linkage hierarchical clustering on `1 - correlation`. Requires
ggplot2.

## Usage

``` r
plot_correlation(sigma, cluster = TRUE, show_values = ncol(sigma) <= 15)
```

## Arguments

- sigma:

  Square symmetric covariance or correlation matrix.

- cluster:

  Order assets by hierarchical clustering.

- show_values:

  Print the correlations in the tiles.

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  plot_correlation(stats::cov(sim_returns[, 1:12]))
}
```
