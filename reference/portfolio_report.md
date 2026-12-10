# Render a parameterised portfolio report

Renders the "Portfolio report (ucitsfolio)" R Markdown template to HTML:
data summary, correlation structure, in-sample frontier, allocation,
out-of-sample backtest against Equal weight and compliance. The same
template is available in RStudio under File \> New File \> R Markdown \>
From Template. Requires rmarkdown and ggplot2 (and tidyquant when
`tickers` is given).

## Usage

``` r
portfolio_report(
  tickers = NULL,
  ...,
  output_file = "portfolio-report.html",
  output_dir = tempdir()
)
```

## Arguments

- tickers:

  Character vector of tickers to download with
  [`fetch_returns()`](https://albertobergamo.github.io/ucitsfolio/reference/fetch_returns.md),
  or `NULL` to use the simulated
  [sim_returns](https://albertobergamo.github.io/ucitsfolio/reference/sim_returns.md)
  and
  [sim_assets](https://albertobergamo.github.io/ucitsfolio/reference/sim_assets.md)
  (offline).

- ...:

  Further template parameters: `issuers` (named character vector ticker
  -\> issuer; default each ticker its own issuer), `from`, `to`,
  `period` (`"weekly"`, `"monthly"`, `"daily"`), `rule` (`"ucits"`,
  `"box"`, `"long_only"`), `max_weight` (box only), `buffer` (for
  `"ucits"` all limits, for `"box"` `max_weight`, are multiplied by
  `1 - buffer` in the optimiser; the compliance log keeps the legal
  limits), `title`, `objective` (`"max_sharpe"`, `"min_variance"`),
  `covariance` (`"ledoit_wolf"`, `"sample"`, `"rmt_clip"`), `window`,
  `rebalance_every` and `cost_bps`.

- output_file:

  File name of the HTML report.

- output_dir:

  Directory of the report; defaults to tempdir().

## Value

The path of the report, invisibly.

## Examples

``` r
if (requireNamespace("rmarkdown", quietly = TRUE) &&
    requireNamespace("ggplot2", quietly = TRUE) &&
    rmarkdown::pandoc_available()) {
  # \donttest{
    portfolio_report(rule = "box", max_weight = 0.25, output_dir = tempdir())
  # }
}
```
