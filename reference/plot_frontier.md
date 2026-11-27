# Plot constrained efficient frontiers

Draws one or several frontiers from
[`efficient_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/efficient_frontier.md).
Returns and volatilities are annualised (`ret * periods_per_year`,
`vol * sqrt(periods_per_year)`). Individual assets are grey points; on
each frontier the minimum-variance point is a triangle and the
maximum-Sharpe point a diamond, both labelled. Asset labels use ggrepel
when installed and `check_overlap` otherwise. Requires ggplot2.

## Usage

``` r
plot_frontier(x, periods_per_year = 52, label_assets = TRUE)
```

## Arguments

- x:

  An `efficient_frontier` object, or a named list of them (overlaid,
  coloured by name; the asset cloud is taken from the first).

- periods_per_year:

  Annualisation factor; use 1 to keep per-period units.

- label_assets:

  Label the individual assets with their tickers.

## Value

A `ggplot` object.

## See also

[`efficient_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/efficient_frontier.md)

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  x <- sim_returns[, 1:20]
  sg <- cov_estimate(x, "ledoit_wolf")
  fr <- efficient_frontier(colMeans(x), sg,
                           list(LongOnly(), BoxConstraint(0, 0.25)),
                           assets = unname(sim_assets[1:20]), n_points = 15)
  plot_frontier(fr)
}
```
