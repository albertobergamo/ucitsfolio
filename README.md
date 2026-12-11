# ucitsfolio

Constrained portfolio construction in R with the UCITS 5/10/40 issuer diversification rule.

<!-- badges: start -->
[![R-CMD-check](https://github.com/albertobergamo/ucitsfolio/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/albertobergamo/ucitsfolio/actions/workflows/R-CMD-check.yaml)
[![pkgdown site](https://img.shields.io/badge/docs-pkgdown-blue)](https://albertobergamo.github.io/ucitsfolio/)
[![License: GPL-3](https://img.shields.io/badge/license-GPL--3-blue.svg)](https://github.com/albertobergamo/ucitsfolio/blob/main/LICENSE.md)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

![Constrained efficient frontiers](man/figures/frontier.png)

*In-sample illustration on 32 US large caps; see the [real-data article](https://albertobergamo.github.io/ucitsfolio/articles/real-data.html).*

## What it does

- Constraints (long-only, full investment, box, group caps and the UCITS 5/10/40 rule) are checked at issuer level and return a violations table.
- Three covariance estimators: sample, Ledoit-Wolf shrinkage and random-matrix (RMT) eigenvalue clipping.
- A quadratic-programming optimiser with three objectives: minimum variance, mean-variance and maximum Sharpe.
- A no-look-ahead rolling backtest with transaction costs and a constraint compliance log.
- ggplot2 plots for frontiers, allocations, performance, drawdowns, correlations, compliance and eigenvalue spectra.

## Use it on your own tickers

```r
library(ucitsfolio)
portfolio_report(c("AAPL", "MSFT", "JPM", "XOM", "PG", "JNJ"), rule = "box", max_weight = 0.25,
                 from = "2018-01-01")
```

With `rule = "ucits"` the universe needs at least 16 distinct issuers. The same report is available in RStudio as a template (File > New File > R Markdown > From Template). `fetch_returns()` and `returns_from_prices()` give you the returns matrix directly.

## A result from the real-data article

The article backtests a maximum-Sharpe strategy (Ledoit-Wolf covariance) on 32 US large caps. The optimiser uses limits tightened by a buffer; compliance is always checked at the legal limits.

| Buffer | Periods with a breach | Sharpe | Mean annual turnover |
|:-------|----------------------:|-------:|---------------------:|
| 0%     | 100.0%           | 1.10   | 220%                 |
| 5%     | 89.8%            | 1.16   | 218%                 |
| 10%    | 52.6%            | 1.15   | 210%                 |
| 20%    | 1.3%             | 1.08   | 200%                 |

Breaches are counted after price drift. The universe is today's large caps, chosen with hindsight, so the Sharpe ratios illustrate the buffer trade-off and are not an estimate of future performance. Full details are in the [article](https://albertobergamo.github.io/ucitsfolio/articles/real-data.html).

## Installation

```r
# install.packages("remotes")
remotes::install_github("albertobergamo/ucitsfolio")
```

## Example

```r
library(ucitsfolio)
assets <- unname(sim_assets)
cons <- list(LongOnly(), FullInvestment(), Ucits51040())
opt <- function(returns, assets)
  optimise_weights(colMeans(returns), cov_estimate(returns, "ledoit_wolf"), cons,
                   "max_sharpe", rf = 0, assets = assets)
st <- Strategy("lw-ucits", opt, constraints = cons, rebalance_every = 13)
res <- backtest(sim_returns, st, assets = assets, window = 104, cost_bps = 10)
summary(res, periods_per_year = 52)
plot_drawdown(res)
```

See `vignette("ucitsfolio")` for a full walk-through on simulated data.

## Scope and limits

- Only the 5/10/40 rule of Article 52 of the UCITS Directive is modelled.
- The UCITS optimiser is a heuristic: it returns compliant weights, which are not guaranteed to be globally optimal.
  For the UCITS 5/10/40 minimum-variance portfolio (branch and bound) and for VaR model validation, see the
  companion package [riskbench](https://github.com/albertobergamo/riskbench).
- This is research and teaching code, not investment advice.

The same rule is the constraint set of my MSc thesis on UCITS-constrained reinforcement learning for portfolio rebalancing (Ca' Foscari University of Venice, 2026).

The package grew out of a course project for "R Coding and Finance Analytics" at Ca' Foscari University of Venice.
