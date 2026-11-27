# Constrained portfolio construction with ucitsfolio

This vignette uses only simulated data shipped with the package:
`sim_returns` (260 weekly simple returns of 32 assets from a
three-factor model) and `sim_assets` (32 `Asset` objects over 24
issuers; eight issuers hold both an equity and a bond).

``` r

dim(sim_returns)
#> [1] 260  32
table(vapply(sim_assets, function(a) a@asset_class, ""))
#> 
#>      bond commodity    equity 
#>        10         6        16
issuer <- vapply(sim_assets, function(a) a@issuer, "")
table(table(issuer))  # assets per issuer
#> 
#>  1  2 
#> 16  8
```

## Covariance estimators

With 32 assets and 260 weeks the sample covariance is noisy.
[`cov_estimate()`](https://albertobergamo.github.io/ucitsfolio/reference/cov_estimate.md)
offers Ledoit-Wolf shrinkage and random-matrix-theory eigenvalue
clipping.

``` r

est <- c("sample", "ledoit_wolf", "rmt_clip")
covs <- lapply(setNames(est, est), function(m) cov_estimate(sim_returns, m))
cond <- vapply(covs, kappa, numeric(1), exact = TRUE)
round(cond)  # condition numbers
#>      sample ledoit_wolf    rmt_clip 
#>        1213         543         873
attr(covs$rmt_clip, "eigen_clipped")
#>  [1] 11.8462038  7.2586561  4.1561768  0.3013436  0.3013436  0.3013436
#>  [7]  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436
#> [13]  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436
#> [19]  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436
#> [25]  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436  0.3013436
#> [31]  0.3013436  0.3013436
```

## Issuer-aware UCITS optimisation

The UCITS 5/10/40 rule is applied to issuer totals: no issuer above 10%,
and issuers above 5% add up to at most 40%.

``` r

cons <- list(LongOnly(), FullInvestment(), Ucits51040())
mu <- colMeans(sim_returns)
w <- optimise_weights(mu, covs$ledoit_wolf, cons,
                      objective = "mean_variance", risk_aversion = 10,
                      assets = unname(sim_assets))
tot <- sort(tapply(w, issuer, sum), decreasing = TRUE)
round(head(tot, 8), 3)
#> ISS03 ISS02 ISS05 ISS01 ISS13 ISS14 ISS18 ISS16 
#>  0.10  0.10  0.10  0.10  0.05  0.05  0.05  0.05
c(sum = sum(w), max_issuer = max(tot), above_5pct = sum(tot[tot > 0.05 + 1e-8]))
#>        sum max_issuer above_5pct 
#>        1.0        0.1        0.4
is_satisfied(Ucits51040(), w, unname(sim_assets))
#> [1] TRUE
#> attr(,"violations")
#> [1] rule  asset value limit
#> <0 rows> (or 0-length row.names)
```

``` r

fr <- efficient_frontier(mu, covs$ledoit_wolf, list(LongOnly(), Ucits51040()),
                         assets = unname(sim_assets), n_points = 12)
plot_frontier(fr, label_assets = FALSE)
```

![](ucitsfolio_files/figure-html/frontier-1.png)

## Backtest of three strategies

One strategy per covariance estimator, each re-optimising every 13 weeks
on a trailing 104-week window under the same constraints and 10 bps
costs.

``` r

make_strategy <- function(method) {
  Strategy(method,
           function(returns, assets) {
             optimise_weights(colMeans(returns), cov_estimate(returns, method),
                              cons, objective = "mean_variance",
                              risk_aversion = 10, assets = assets)
           },
           constraints = cons, rebalance_every = 13)
}
results <- lapply(est, function(m)
  backtest(sim_returns, make_strategy(m), assets = unname(sim_assets),
           window = 104, cost_bps = 10))
names(results) <- est
results$ledoit_wolf
#> BacktestResult: ledoit_wolf 
#>   Periods: 156 | assets: 32 | cost: 10 bps
#>   Compliance log rows: 504
```

``` r

tab <- t(vapply(results, summary, numeric(10), periods_per_year = 52))
knitr::kable(round(tab, 3))
```

|  | ann_return | ann_vol | sharpe | max_drawdown | mean_turnover | var_95 | cvar_95 | var_99 | cvar_99 | n_drift_breaches |
|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| sample | -0.014 | 0.077 | -0.178 | -0.084 | 0.045 | 0.017 | 0.019 | 0.022 | 0.023 | 156 |
| ledoit_wolf | -0.016 | 0.081 | -0.193 | -0.114 | 0.045 | 0.019 | 0.020 | 0.021 | 0.023 | 156 |
| rmt_clip | -0.007 | 0.076 | -0.088 | -0.089 | 0.043 | 0.016 | 0.019 | 0.021 | 0.022 | 156 |

`n_drift_breaches` counts compliance-log rows where weights, after
drifting with market returns between rebalances, no longer satisfy a
constraint. The backtest logs such breaches and does not repair them.

``` r

plot_weights(results, top_n = 8)
```

![](ucitsfolio_files/figure-html/plots-1.png)

``` r

plot_drawdown(results)
```

![](ucitsfolio_files/figure-html/plots-2.png)

## Real data

Real prices can be fetched with tidyquant. This chunk is not evaluated,
since it needs network access.

``` r

library(tidyquant)
tickers <- c("SPY", "AGG", "GLD", "EFA")
px <- tq_get(tickers, from = "2015-01-01")
wide <- tidyr::pivot_wider(px[, c("symbol", "date", "adjusted")],
                           names_from = symbol, values_from = adjusted)
r <- as.matrix(wide[-1, -1] / wide[-nrow(wide), -1] - 1)
rownames(r) <- as.character(wide$date[-1])
res <- backtest(r, make_strategy("ledoit_wolf"), window = 252)
```
