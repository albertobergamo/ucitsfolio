# ucitsport

ucitsport turns an exam-era portfolio toolkit into a tested, installable R package. It provides S4 classes for assets, portfolios and strategies, portfolio constraints (long-only, full investment, box, group caps and the issuer-aware UCITS 5/10/40 rule) and robust covariance estimators (Ledoit-Wolf, RMT clipping). A constrained quadratic-programming optimiser feeds a rolling-window backtest that logs constraint compliance, with ggplot2 plots for frontiers, weights and drawdowns.

## Installation

```r
# install.packages("remotes")
remotes::install_github("<user>/ucitsport")
```

## Example

```r
library(ucitsport)
assets <- unname(sim_assets)
cons <- list(LongOnly(), FullInvestment(), Ucits51040())
opt <- function(returns, assets)
  optimise_weights(colMeans(returns), cov_estimate(returns, "ledoit_wolf"), cons,
                   "mean_variance", risk_aversion = 10, assets = assets)
st <- Strategy("lw-ucits", opt, constraints = cons, rebalance_every = 13)
res <- backtest(sim_returns, st, assets = assets, window = 104, cost_bps = 10)
summary(res, periods_per_year = 52)
plot_drawdown(res)
```

See `vignette("ucitsport")` for a full walk-through on simulated data.
