# Plot the eigenvalue spectrum of covariance estimators

For each
[`cov_estimate()`](https://albertobergamo.github.io/ucitsfolio/reference/cov_estimate.md)
method, the eigenvalues of the implied correlation matrix against their
rank on a log10 axis, with the Marchenko-Pastur upper edge
`(1 + sqrt(N / T))^2` as a dashed line. Eigenvalues below 1e-10 (the
null space of a singular sample covariance) are not drawn. Requires
ggplot2.

## Usage

``` r
plot_spectrum(returns)
```

## Arguments

- returns:

  A T x N numeric matrix of returns.

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  plot_spectrum(sim_returns[, 1:20])
}
```
