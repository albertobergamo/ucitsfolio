# UCITS 5/10/40 on real data

The package implements the UCITS 5/10/40 rule at the level of the
issuer: at most 10% of the portfolio may be held in a single issuer, and
the issuers whose weight is above 5% may not add up to more than 40%.
Assets of the same issuer are added together before the rule is checked.

This article compares a long-only box constraint with the rule on a
universe of US large caps: it traces constrained efficient frontiers,
runs rolling out-of-sample backtests of several strategies and
covariance estimators, and studies how often the weights breach the rule
after price drift. The [Summary of findings](#summary-of-findings)
collects the main numbers.

## 1. Data

Data preparation code

``` r

universe <- data.frame(
  ticker = c("AAPL", "MSFT", "NVDA", "GOOGL", "GOOG", "AVGO", "ORCL", "CSCO",
             "AMZN", "HD", "MCD", "DIS", "PG", "KO", "PEP", "WMT", "COST",
             "JNJ", "UNH", "MRK", "PFE", "ABT", "JPM", "BAC", "V", "MA",
             "XOM", "CVX", "CAT", "HON", "UNP", "NEE"),
  sector = c(rep("Technology", 8), "Consumer Discretionary",
             "Consumer Discretionary", "Consumer Discretionary",
             "Communication Services", rep("Consumer Staples", 5),
             rep("Health Care", 5), rep("Financials", 4), "Energy", "Energy",
             "Industrials", "Industrials", "Industrials", "Utilities"),
  stringsAsFactors = FALSE)
universe$sector[universe$ticker %in% c("GOOGL", "GOOG")] <- "Communication Services"
universe$issuer <- ifelse(universe$ticker %in% c("GOOGL", "GOOG"), "Alphabet",
                          universe$ticker)
universe <- universe[, c("ticker", "issuer", "sector")]

cache <- "../../data-raw/cache/prices.rds"
if (file.exists(cache)) {
  prices <- readRDS(cache)
} else {
  dir.create(dirname(cache), recursive = TRUE, showWarnings = FALSE)
  prices <- tidyquant::tq_get(universe$ticker, get = "stock.prices",
                              from = "2015-01-01", to = "2025-12-31")
  saveRDS(prices, cache)
}
stopifnot(all(universe$ticker %in% prices$symbol))

prices <- prices[prices$symbol %in% universe$ticker, ]
returns <- returns_from_prices(prices, "weekly")
n_obs <- nrow(returns); n_assets <- ncol(returns)
assets <- lapply(seq_len(n_assets), function(i)
  Asset(universe$ticker[i], "equity", universe$issuer[i]))
```

The universe has 32 tickers from 31 issuers (GOOGL and GOOG share the
issuer Alphabet).

| Sector                 | Tickers                            |
|:-----------------------|:-----------------------------------|
| Technology             | AAPL, MSFT, NVDA, AVGO, ORCL, CSCO |
| Communication Services | GOOGL, GOOG, DIS                   |
| Consumer Discretionary | AMZN, HD, MCD                      |
| Consumer Staples       | PG, KO, PEP, WMT, COST             |
| Health Care            | JNJ, UNH, MRK, PFE, ABT            |
| Financials             | JPM, BAC, V, MA                    |
| Energy                 | XOM, CVX                           |
| Industrials            | CAT, HON, UNP                      |
| Utilities              | NEE                                |

The sample runs from 2015-01-09 to 2025-12-30: T = 574 weekly simple
returns on N = 32 assets. Prices are downloaded from Yahoo Finance when
the article is precompiled and are not redistributed with the package;
only the figures and tables derived from them are committed.

## 2. Correlation structure

``` r

sigma_lw <- cov_estimate(returns, "ledoit_wolf")
plot_correlation(sigma_lw)
```

![Heatmap of pairwise correlations between the 32 stocks, ordered by
hierarchical clustering; most pairs are positively
correlated.](figures/real-data-correlation-1.png)

Correlation heatmap of the 32 assets, Ledoit-Wolf covariance

``` r

plot_spectrum(returns)
```

![Line chart of correlation-matrix eigenvalues by rank on a log scale
for the sample, Ledoit-Wolf and RMT-clipped estimators, with the
Marchenko-Pastur upper edge as a dashed
line.](figures/real-data-spectrum-1.png)

Eigenvalue spectrum of the correlation matrix for three covariance
estimators

``` r

plot_spectrum(tail(returns, 104))
```

![Line chart of correlation-matrix eigenvalues by rank on a log scale
for three estimators on the last 104 weeks, with the Marchenko-Pastur
upper edge as a dashed line.](figures/real-data-spectrum-window-1.png)

Eigenvalue spectrum of the correlation matrix, last 104 weeks

In the full sample N/T = 0.056 and the Marchenko-Pastur upper edge is
1.53; the largest eigenvalue of the sample correlation matrix is 12.61
and 3 eigenvalues lie above the edge. In the last 104 weeks N/T = 0.308
and the edge is 2.42. The backtest in section 5 estimates the covariance
on 104-week windows.

## 3. The cost of the rule (in-sample, illustration only)

Expected returns are the full-sample means, so the results below are
in-sample and are shown only to compare the two constraint sets.

``` r

mu <- colMeans(returns)
cons_a <- list(LongOnly(), BoxConstraint(0, 0.25))
cons_b <- list(LongOnly(), Ucits51040())
fr_a <- efficient_frontier(mu, sigma_lw, cons_a, assets, rf = 0, n_points = 25)
fr_b <- efficient_frontier(mu, sigma_lw, cons_b, assets, rf = 0, n_points = 25)
p_frontier <- plot_frontier(list("Box 25%" = fr_a, "UCITS 5/10/40" = fr_b),
                            periods_per_year = 52)
p_frontier
```

![Annualised return against volatility for two efficient frontiers, with
the minimum-variance and maximum-Sharpe points marked and the single
assets in grey.](figures/real-data-frontier-1.png)

Constrained efficient frontiers: 25% box versus UCITS 5/10/40
(in-sample)

The UCITS frontier is traced by the heuristic, so it is not guaranteed
to be concave.

``` r

pick <- function(fr, kind, name) {
  r <- fr[fr$kind == kind, ]
  data.frame(Constraints = name,
             Point = c(min_variance = "Min variance", max_sharpe = "Max Sharpe")[[kind]],
             `Return` = pct(r$ret * 52), Volatility = pct(r$vol * sqrt(52)),
             Sharpe = round(r$ret * 52 / (r$vol * sqrt(52)), 2),
             check.names = FALSE)
}
tab_fr <- rbind(pick(fr_a, "min_variance", "Box 25%"),
                pick(fr_a, "max_sharpe", "Box 25%"),
                pick(fr_b, "min_variance", "UCITS 5/10/40"),
                pick(fr_b, "max_sharpe", "UCITS 5/10/40"))
knitr::kable(tab_fr, row.names = FALSE, align = "llrrr")
```

| Constraints   | Point        | Return | Volatility | Sharpe |
|:--------------|:-------------|-------:|-----------:|-------:|
| Box 25%       | Min variance |  13.3% |      12.7% |   1.04 |
| Box 25%       | Max Sharpe   |  31.1% |      19.3% |   1.61 |
| UCITS 5/10/40 | Min variance |  13.7% |      13.0% |   1.05 |
| UCITS 5/10/40 | Max Sharpe   |  23.8% |      16.0% |   1.48 |

The in-sample maximum Sharpe ratio (annualised, rf = 0) is 1.61 under
the 25% box and 1.48 under the UCITS rule.

## 4. Max-Sharpe allocation under UCITS

``` r

w_ms <- optimise_weights(mu, sigma_lw, cons_b, objective = "max_sharpe",
                         rf = 0, assets = assets)
plot_allocation(w_ms, assets, ucits = Ucits51040())
```

![Horizontal bars of issuer weights with dashed lines at the 5% and 10%
limits; issuers above 5% are
highlighted.](figures/real-data-allocation-1.png)

Max-Sharpe allocation under UCITS, by issuer

The allocation holds 19 positions (weight of at least 0.01%) across 18
issuers.

## 5. Out-of-sample backtest

Rolling window of 104 weeks, rebalancing every 13 weeks, proportional
costs of 10 bps per unit of turnover. Each optimiser falls back to
minimum variance with the same constraints if the requested optimisation
fails; the fallbacks are counted.

``` r

fallbacks <- new.env()
make_opt <- function(key, objective, method, constraints) {
  fallbacks[[key]] <- 0L
  function(r, a) {
    sg <- cov_estimate(r, method)
    tryCatch(
      optimise_weights(colMeans(r), sg, constraints, objective = objective,
                       rf = 0, assets = a),
      error = function(e) {
        fallbacks[[key]] <- fallbacks[[key]] + 1L
        optimise_weights(colMeans(r), sg, constraints,
                         objective = "min_variance", assets = a)
      })
  }
}
strat <- function(name, objective, method, constraints)
  Strategy(name, make_opt(name, objective, method, constraints), constraints,
           rebalance_every = 13)
ucits <- list(LongOnly(), Ucits51040())
strategies <- list(
  Strategy("Equal weight", function(r, a) rep(1 / ncol(r), ncol(r)),
           rebalance_every = 13),
  strat("Min variance UCITS (sample)", "min_variance", "sample", ucits),
  strat("Min variance UCITS (Ledoit-Wolf)", "min_variance", "ledoit_wolf", ucits),
  strat("Min variance UCITS (RMT clip)", "min_variance", "rmt_clip", ucits),
  strat("Max Sharpe UCITS (Ledoit-Wolf)", "max_sharpe", "ledoit_wolf", ucits),
  strat("Max Sharpe Box 25% (Ledoit-Wolf)", "max_sharpe", "ledoit_wolf", cons_a))
res <- lapply(strategies, backtest, returns = returns, assets = assets,
              window = 104, cost_bps = 10)
names(res) <- vapply(strategies, function(s) s@name, "")
# Long-only comparison strategies (kept out of the plots and main tables)
lo <- list(
  strat("Min variance long-only (sample)", "min_variance", "sample", list(LongOnly())),
  strat("Min variance long-only (Ledoit-Wolf)", "min_variance", "ledoit_wolf", list(LongOnly())),
  strat("Min variance long-only (RMT clip)", "min_variance", "rmt_clip", list(LongOnly())))
res_lo <- lapply(lo, backtest, returns = returns, assets = assets,
                 window = 104, cost_bps = 10)
names(res_lo) <- vapply(lo, function(s) s@name, "")
n_reb <- ceiling(length(res[[1]]@returns) / 13)
fb <- vapply(c(names(res)[-1], names(res_lo)), function(k) fallbacks[[k]], integer(1))
knitr::kable(data.frame(Strategy = names(fb), Fallbacks = unname(fb),
                        Rebalances = n_reb), row.names = FALSE)
```

| Strategy                             | Fallbacks | Rebalances |
|:-------------------------------------|----------:|-----------:|
| Min variance UCITS (sample)          |         0 |         37 |
| Min variance UCITS (Ledoit-Wolf)     |         0 |         37 |
| Min variance UCITS (RMT clip)        |         0 |         37 |
| Max Sharpe UCITS (Ledoit-Wolf)       |         0 |         37 |
| Max Sharpe Box 25% (Ledoit-Wolf)     |         0 |         37 |
| Min variance long-only (sample)      |         0 |         37 |
| Min variance long-only (Ledoit-Wolf) |         0 |         37 |
| Min variance long-only (RMT clip)    |         0 |         37 |

The out-of-sample period covers 470 weeks (2017-01-06 to 2025-12-30).

``` r

plot_performance(res[c(1, 2, 3, 4)])
```

![Lines of cumulative wealth for Equal weight and minimum-variance
strategies using sample, Ledoit-Wolf and RMT-clipped
covariance.](figures/real-data-perf-minvar-1.png)

Growth of 1: Equal weight and the three minimum-variance strategies

``` r

plot_performance(res[c(1, 5, 6)])
```

![Lines of cumulative wealth for Equal weight and maximum-Sharpe
strategies under UCITS and a 25%
box.](figures/real-data-perf-maxsharpe-1.png)

Growth of 1: Equal weight and the two maximum-Sharpe strategies

``` r

plot_drawdown(res[c("Equal weight", "Min variance UCITS (Ledoit-Wolf)",
                    "Max Sharpe UCITS (Ledoit-Wolf)")])
```

![Underwater lines showing the decline from the running wealth maximum
for three strategies.](figures/real-data-drawdown-1.png)

Drawdown of Equal weight and two UCITS strategies

``` r

sm <- t(vapply(res, summary, numeric(10), periods_per_year = 52))
tab <- data.frame(
  Strategy = rownames(sm),
  `Ann. return` = pct(sm[, "ann_return"]), `Ann. vol` = pct(sm[, "ann_vol"]),
  Sharpe = round(sm[, "sharpe"], 2), `Max drawdown` = pct(sm[, "max_drawdown"]),
  `CVaR 95% (weekly)` = pct(sm[, "cvar_95"]),
  `Mean annual turnover` = pct(sm[, "mean_turnover"] * 52, 0),
  check.names = FALSE)
knitr::kable(tab, row.names = FALSE, align = "lrrrrrr")
```

| Strategy | Ann. return | Ann. vol | Sharpe | Max drawdown | CVaR 95% (weekly) | Mean annual turnover |
|:---|---:|---:|---:|---:|---:|---:|
| Equal weight | 19.7% | 16.0% | 1.23 | -28.8% | 5.3% | 42% |
| Min variance UCITS (sample) | 13.0% | 14.5% | 0.90 | -27.6% | 4.9% | 177% |
| Min variance UCITS (Ledoit-Wolf) | 13.3% | 14.4% | 0.92 | -27.8% | 4.8% | 161% |
| Min variance UCITS (RMT clip) | 12.9% | 14.6% | 0.89 | -29.0% | 4.9% | 173% |
| Max Sharpe UCITS (Ledoit-Wolf) | 18.1% | 16.4% | 1.10 | -26.9% | 5.2% | 220% |
| Max Sharpe Box 25% (Ledoit-Wolf) | 20.6% | 18.8% | 1.10 | -27.2% | 5.9% | 266% |

The Sharpe ratio of Equal weight is 1.23; the highest among the
optimised strategies is 1.10 (Max Sharpe UCITS (Ledoit-Wolf)). Across
the three minimum-variance estimators the Sharpe ratio ranges from 0.89
to 0.92. In this sample no optimised strategy has a higher Sharpe ratio
than Equal weight, which is consistent with DeMiguel, Garlappi and Uppal
(2009).

``` r

sm_lo <- t(vapply(res_lo, summary, numeric(10), periods_per_year = 52))
rng <- function(m, col) diff(range(m[, col]))
rg <- data.frame(
  Constraints = c("UCITS 5/10/40", "Long-only"),
  `Sharpe range` = c(rng(sm[2:4, , drop = FALSE], "sharpe"), rng(sm_lo, "sharpe")),
  `Ann. vol range (pp)` = 100 * c(rng(sm[2:4, , drop = FALSE], "ann_vol"), rng(sm_lo, "ann_vol")),
  check.names = FALSE)
knitr::kable(rg, digits = 2, row.names = FALSE)
```

| Constraints   | Sharpe range | Ann. vol range (pp) |
|:--------------|-------------:|--------------------:|
| UCITS 5/10/40 |         0.04 |                0.16 |
| Long-only     |         0.07 |                0.46 |

``` r

jm <- rg[2, 2] > rg[1, 2] && rg[2, 3] > rg[1, 3]
```

The table gives the range (maximum minus minimum) across the sample,
Ledoit-Wolf and RMT-clipped covariance estimators of the
minimum-variance strategies, with and without the UCITS rule. Both
ranges are larger without the rule, which is consistent with Jagannathan
and Ma (2003), who show that imposing weight constraints can reduce the
effect of estimation error on minimum-variance portfolios.

The Sharpe ratio of the 25% box minus that of the UCITS rule is 0.13
in-sample (section 3) and -0.01 out-of-sample (maximum Sharpe,
Ledoit-Wolf). The in-sample ratios use arithmetic mean returns
annualised by multiplying by 52, whereas
[`summary()`](https://rdrr.io/r/base/summary.html) annualises returns
geometrically, so the two Sharpe ratios are computed on different return
conventions.

Costs are included in all figures above (10 bps per unit of turnover).
Turnover includes the first trade from cash.

## 6. Passive breaches and the compliance buffer

At every rebalance the target weights satisfy the constraints (the
compliance log has no breach at stage “rebalance”). Breaches arise from
price drift between rebalances: the check runs at the end of every week
on the weights as they have drifted since the last rebalance (up to 13
weeks), with no safety buffer. The optimum lies on the limits, so any
drift away from them is recorded as a breach.

A simple remedy is to optimise against tightened limits. For a buffer
`b` the optimiser uses
`Ucits51040(single = 0.05 * (1 - b), max = 0.10 * (1 - b), aggregate = 0.40 * (1 - b))`,
while the compliance log keeps checking the legal limits. The experiment
uses Max Sharpe (Ledoit-Wolf) with the same window, rebalancing, costs
and fallback wrapper as section 5.

``` r

buffers <- c(0, 0.05, 0.10, 0.20)
res_b <- lapply(buffers, function(b) {
  key <- paste0("Buffer ", pct(b, 0))
  cons_opt <- list(LongOnly(), Ucits51040(0.05 * (1 - b), 0.10 * (1 - b),
                                          0.40 * (1 - b)))
  st <- Strategy(key, make_opt(key, "max_sharpe", "ledoit_wolf", cons_opt),
                 ucits, rebalance_every = 13)
  backtest(returns, st, assets = assets, window = 104, cost_bps = 10)
})
names(res_b) <- paste0("Buffer ", pct(buffers, 0))
n_per <- length(res_b[[1]]@returns)
sb <- t(vapply(res_b, summary, numeric(10), periods_per_year = 52))
br <- function(r, stage) {
  cl <- r@compliance
  length(unique(cl$step[cl$stage == stage & !cl$satisfied]))
}
n_drift <- vapply(res_b, br, integer(1), stage = "drift")
n_reb_b <- vapply(res_b, br, integer(1), stage = "rebalance")
fb_b <- vapply(names(res_b), function(k) fallbacks[[k]], integer(1))
all_zero <- all(n_reb_b == 0) && all(fb_b == 0)
tab_b <- data.frame(
  Buffer = pct(buffers, 0),
  `Breach periods after drift` = n_drift,
  `Share of periods` = pct(n_drift / n_per),
  `Breaches at rebalance` = n_reb_b,
  `Ann. return` = pct(sb[, "ann_return"]), `Ann. vol` = pct(sb[, "ann_vol"]),
  Sharpe = round(sb[, "sharpe"], 2),
  `Mean annual turnover` = pct(sb[, "mean_turnover"] * 52, 0),
  Fallbacks = unname(fb_b),
  check.names = FALSE)
if (all_zero) tab_b <- tab_b[, !names(tab_b) %in% c("Breaches at rebalance", "Fallbacks")]
```

The number of breaches at rebalance and the number of optimiser
fallbacks are zero for every buffer.

| Buffer | Breach periods after drift | Share of periods | Ann. return | Ann. vol | Sharpe | Mean annual turnover |
|:---|---:|---:|---:|---:|---:|---:|
| 0% | 470 | 100.0% | 18.1% | 16.4% | 1.10 | 220% |
| 5% | 422 | 89.8% | 19.1% | 16.4% | 1.16 | 218% |
| 10% | 247 | 52.6% | 18.6% | 16.2% | 1.15 | 210% |
| 20% | 6 | 1.3% | 17.6% | 16.2% | 1.08 | 200% |

``` r

plot_compliance(res_b[["Buffer 0%"]])
```

![Tiles by period for each constraint, coloured compliant or breach,
with a rug marking rebalance dates; buffer
0%.](figures/real-data-compliance-b0-1.png)

Compliance after drift, Max Sharpe UCITS, buffer 0%

``` r

plot_compliance(res_b[["Buffer 10%"]])
```

![Tiles by period for each constraint, coloured compliant or breach,
with a rug marking rebalance dates; buffer
10%.](figures/real-data-compliance-b10-1.png)

Compliance after drift, Max Sharpe UCITS, buffer 10%

The share of periods with a breach after drift is 100.0% at a buffer of
0% and 1.3% at 20%; the Sharpe ratio is 1.10 and 1.08 respectively.
Differences in Sharpe ratio across buffers are small and are not tested
for statistical significance.

## 7. Summary of findings

- In-sample, the maximum Sharpe ratio is 1.61 under the 25% box and 1.48
  under the UCITS rule (section 3).
- Out-of-sample, Equal weight has a Sharpe ratio of 1.23; among the
  strategies of section 5 the best optimised one is Max Sharpe UCITS
  (Ledoit-Wolf) with 1.10.
- The range of the Sharpe ratio across the three covariance estimators
  is 0.04 with the UCITS rule and 0.07 long-only (volatility: 0.16 and
  0.46 percentage points).
- Max Sharpe with the UCITS rule breaches it after drift in 100.0% of
  periods at a buffer of 0% (Sharpe 1.10) and in 1.3% at 20% (Sharpe
  1.08).

## 8. Limitations

- The universe is chosen with hindsight: it consists of today’s large
  caps.
- Section 3 is in-sample and is an illustration of the constraint sets
  only.
- Only the 5/10/40 rule of Article 52 of the UCITS Directive is
  modelled.
- The UCITS optimiser is a heuristic: it returns compliant weights,
  which are not guaranteed to be globally optimal.
- The risk-free rate is set to zero.
- Transaction costs are flat and proportional to turnover.

## References

- DeMiguel, V., Garlappi, L. and Uppal, R. (2009). Optimal versus naive
  diversification: How inefficient is the 1/N portfolio strategy?
  *Review of Financial Studies*, 22(5), 1915-1953.
- Jagannathan, R. and Ma, T. (2003). Risk reduction in large portfolios:
  Why imposing the wrong constraints helps. *Journal of Finance*, 58(4),
  1651-1684.
