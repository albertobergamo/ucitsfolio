# Changelog

## ucitsfolio 0.3.2

- The README licence badge links to LICENSE.md on GitHub (the file is
  not in the package).

## ucitsfolio 0.3.1

- [`portfolio_report()`](https://albertobergamo.github.io/ucitsfolio/reference/portfolio_report.md)
  writes to [`tempdir()`](https://rdrr.io/r/base/tempfile.html) by
  default (CRAN policy; pass `output_dir` to keep it elsewhere).

- DESCRIPTION cites the covariance methods with DOIs, and the examples
  of
  [`portfolio_report()`](https://albertobergamo.github.io/ucitsfolio/reference/portfolio_report.md)
  and
  [`fetch_returns()`](https://albertobergamo.github.io/ucitsfolio/reference/fetch_returns.md)
  no longer use `\dontrun`.

## ucitsfolio 0.3.0

- [`check_ucits_feasible()`](https://albertobergamo.github.io/ucitsfolio/reference/check_ucits_feasible.md)
  is exported, and the report template calls it through the public API.

- The R-CMD-check workflow matches riskbench: macOS release, Windows
  release, Ubuntu release, Ubuntu devel and Ubuntu oldrel-1. Build
  arguments stay `--no-manual` and `--compact-vignettes=gs+qpdf`.
  `r-lib/actions/setup-r` sets `NOT_CRAN=true`, and `actions/checkout`
  is v6.

- Declare `tidyr` in Suggests. `vignettes/ucitsfolio.Rmd` calls
  [`tidyr::pivot_wider()`](https://tidyr.tidyverse.org/reference/pivot_wider.html)
  in a chunk that is not evaluated.

## ucitsfolio 0.2.1

- [`var_historical()`](https://albertobergamo.github.io/ucitsfolio/reference/var_historical.md)
  and
  [`cvar_historical()`](https://albertobergamo.github.io/ucitsfolio/reference/var_historical.md)
  use an explicit type-1 order statistic, `x_(k)` with
  `k = max(1, ceiling(n * p - 1e-9))`. `stats::quantile(type = 1)`
  returns `x_(k + 1)` when the floating-point product `n * p` lies just
  above an integer (for example `n = 100`, `level = 0.93`, on R 4.5.2);
  the results now do not depend on it. Found during the audit of the
  companion package riskbench.

## ucitsfolio 0.2.0

- The package was renamed from ucitsport to ucitsfolio before its first
  public release.

- New objective `"max_sharpe"` in
  [`optimise_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/optimise_weights.md),
  [`efficient_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/efficient_frontier.md),
  and five new plots
  ([`plot_allocation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_allocation.md),
  [`plot_performance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_performance.md),
  [`plot_correlation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_correlation.md),
  [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md),
  [`plot_spectrum()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_spectrum.md));
  [`plot_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_frontier.md)
  now takes
  [`efficient_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/efficient_frontier.md)
  output.

- A precompiled website article, “UCITS 5/10/40 on real data”, a new
  home page and README, and GitHub Actions workflows for checks and the
  pkgdown site.

- New
  [`returns_from_prices()`](https://albertobergamo.github.io/ucitsfolio/reference/returns_from_prices.md),
  [`fetch_returns()`](https://albertobergamo.github.io/ucitsfolio/reference/fetch_returns.md)
  and
  [`portfolio_report()`](https://albertobergamo.github.io/ucitsfolio/reference/portfolio_report.md),
  plus an R Markdown template “Portfolio report (ucitsfolio)”.

### Development log

- V2-M1:
  [`optimise_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/optimise_weights.md)
  gains `objective = "max_sharpe"` (exact Charnes-Cooper QP) and the
  argument `rf` (per-period risk-free rate).
- V2-M2: new
  [`efficient_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/efficient_frontier.md);
  [`plot_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_frontier.md)
  now takes one or a named list of `efficient_frontier` objects,
  annualises, labels the min-variance and max-Sharpe points and uses
  ggrepel (Suggests) when present.
- V2-M3: new
  [`plot_allocation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_allocation.md),
  [`plot_performance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_performance.md),
  [`plot_correlation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_correlation.md),
  [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md)
  and
  [`plot_spectrum()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_spectrum.md);
  `plot_theme()` gains left-aligned plot titles, light grey major grid
  lines and bold facet strips.
- V2-M4: precompiled pkgdown article “UCITS 5/10/40 on real data”
  (`vignettes/articles/`, regenerated with
  `vignettes/articles/precompile.R`). Not part of the built package;
  prices are cached in `data-raw/cache/` and never committed.
- V2-M4b:
  [`plot_allocation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_allocation.md)
  counts an issuer as above `single` only beyond `weight_tol` (as
  [`is_satisfied()`](https://albertobergamo.github.io/ucitsfolio/reference/is_satisfied.md));
  [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md)
  numbers only repeated constraint classes;
  [`plot_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_frontier.md)
  drops special-point labels for several frontiers;
  [`plot_drawdown()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_drawdown.md)
  draws lines only for more than two strategies;
  [`plot_correlation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_correlation.md)
  x labels at 90 degrees. Article section 6 is now a compliance-buffer
  experiment.

## ucitsfolio 0.1.0

- **Breaking (v0.0.x):** `Strategy` now has slots `constraints` (list of
  `Constraint`) and `rebalance_every` (positive integer, rows); the
  `rebalance_freq` slot is removed.
  [`backtest()`](https://albertobergamo.github.io/ucitsfolio/reference/backtest.md)
  reads both from the strategy and no longer takes `constraints` or
  `rebalance_every` arguments.

- [`optimise_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/optimise_weights.md)
  gains `assets`; UCITS 5/10/40 is now enforced on issuer totals (one QP
  row per issuer, demotion of the smallest large issuer).

- `cov_estimate(method = "rmt_clip")` returns attribute
  `"eigen_clipped"`.

- M4: simulated data (`sim_returns`, `sim_assets`),
  [`plot_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_frontier.md),
  [`plot_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_weights.md),
  [`plot_drawdown()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_drawdown.md),
  vignette, README, pkgdown config and R-CMD-check workflow.

- M1: package skeleton, S4 classes (`Asset`, `Portfolio`, `Strategy`)
  and constraints (`LongOnly`, `FullInvestment`, `BoxConstraint`,
  `GroupCap`, `Ucits51040`) with the
  [`is_satisfied()`](https://albertobergamo.github.io/ucitsfolio/reference/is_satisfied.md)
  generic.

### Decisions

- `legacy/R-FinanceProject/R/02_classes.R` and the `_Bergamo` copy are
  identical; the former was used as reference.
- Legacy `Asset` held an `xts` return series and used
  tibble/dplyr/ggplot2/scales. Those are not allowed imports, so `Asset`
  now carries only `ticker`, `asset_class`, `issuer`; the
  `summary_stats`, `summary` and `plot` methods were dropped (to return
  in later milestones if needed).
- `Portfolio` keeps only `assets` and `weights` (legacy `constraints`
  and `rebalance_freq` slots removed; rebalancing lives on `Strategy`).
  The legacy “at least 2 assets” rule is kept.
- `Strategy` holds `name`, `optimiser` (function) and `rebalance_freq`,
  one of daily/weekly/monthly/quarterly/annual.
- All constraint checks use a tolerance of 1e-8.
- `GroupCap@groups` is a character vector with one group label per asset
  (positional); the cap applies to each group’s summed weight.
- UCITS 5/10/40: weights are aggregated by issuer; an issuer above `max`
  breaches the “max” rule; the summed weight of issuers above `single`
  must not exceed `aggregate`. Weights are assumed long-only for this
  rule.
- M2
  [`optimise_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/optimise_weights.md):
  weights always sum to 1 (full investment is enforced even if
  [`FullInvestment()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
  is not supplied);
  [`Ucits51040()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
  implies long-only and treats every asset as its own issuer (no
  `assets` argument yet); `iterations` counts QPs solved.
  [`is_satisfied()`](https://albertobergamo.github.io/ucitsfolio/reference/is_satisfied.md)
  for `Ucits51040` errors on negative weights.
- With UCITS 5/10/40, full investment needs at least 16 assets (0.4 +
  0.05 \* (N - 4) \>= 1); fewer gives an infeasibility error naming
  `Ucits51040`. The brief’s N in 12..40 test therefore expects that
  error for N \< 16.
- `ledoit_wolf` uses the 1/T-normalised sample covariance as in the 2004
  paper; `sample` uses T - 1.
- M3
  [`backtest()`](https://albertobergamo.github.io/ucitsfolio/reference/backtest.md):
  takes an extra `constraints` argument (Strategy has no constraints
  slot) used only for the compliance log; breaches are logged, never
  repaired. Optimiser signature is `function(returns_window, assets)`;
  the Strategy `rebalance_freq` slot is ignored in favour of
  `rebalance_every`. Returns are simple returns; the start is cash
  (first-trade turnover 1); costs are deducted from the period return
  but drift uses gross returns. The log checks target weights at
  rebalance and drifted weights after every period.
- [`summary()`](https://rdrr.io/r/base/summary.html) on a
  `BacktestResult` returns a named numeric vector; `n_drift_breaches`
  counts unsatisfied post-drift log rows (per constraint per period).
  VaR/CVaR are historical, empirical quantile (type 1), positive losses.
- M2-fix: the gap where
  [`optimise_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/optimise_weights.md)
  was per-asset for UCITS is closed by the `assets` argument (default
  `NULL`: each asset its own issuer). If the demotion loop cannot reach
  compliance it stops with a heuristic-failure error.
- [`Strategy()`](https://albertobergamo.github.io/ucitsfolio/reference/Strategy.md)
  default `rebalance_every` is 21 rows and default `constraints` is an
  empty list.
- With `BoxConstraint(0, 0.08)` plus UCITS, full investment needs N \>=
  17 (0.4 + 0.05 \* (N - 5)); the 200-seed test expects an infeasibility
  error for N = 16 as well as N \< 16 and excludes those seeds from the
  statistics.
- A 20-asset universe with shared issuers is only UCITS-feasible with at
  least 16 distinct issuers; the issuer test uses 17.
- `infeasible_message()` labels the binding cap as BoxConstraint,
  Ucits51040 asset cap or Ucits51040 issuer cap (ties resolved in that
  order).
- M4 plots:
  [`plot_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_weights.md)
  and
  [`plot_drawdown()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_drawdown.md)
  take a `BacktestResult` or a list of them (facets / overlay), and
  [`plot_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_weights.md)
  shows the top assets plus “Other”.
  [`plot_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_frontier.md)
  traces the frontier by solving mean-variance over a risk-aversion grid
  (so every point is constraint-compliant) instead of the legacy
  target-return grid. Legacy `plot_cumulative_returns` and
  `plot_correlation` were not ported (not requested). No ggrepel; labels
  use `check_overlap`. `.data` is taken from
  [`ggplot2::.data`](https://rlang.r-lib.org/reference/dot-data.html) to
  avoid importing rlang.
- M4 data: 16 equities, 10 bonds, 6 commodities; 8 issuers hold an
  equity and a bond. Weekly dates are synthetic (from 2019-01-04). Data
  saved with `version = 2` and xz compression for compatibility.
- M4: the check NOTE “unable to verify current time” appears only
  offline and is environmental.
- V2-M1: `rf` sits after `risk_aversion` and before `assets` in the
  signature, as specified; callers passing `assets` positionally must
  now name it.
- V2-M1: with `max_sharpe`, the QP-NULL error is reported with the fixed
  “max_sharpe infeasible” message rather than `infeasible_message()`; a
  non-positive `sum(y)` is checked inside each QP solve (before
  normalisation).
- V2-M2: `plot_frontier(mu, sigma, ...)` is removed in favour of
  `plot_frontier(efficient_frontier(...))` (v0.1 was never published);
  the vignette is updated. AGENTS.md now allows ggrepel in Suggests and
  runs the check with `_R_CHECK_SYSTEM_CLOCK_=0`.
- V2-M2: grid points identical (1e-10) to the min-variance or max-Sharpe
  point are dropped so each exact point appears once; `n_points` must be
  \>= 2.
- V2-M2: grid points adding no return (gain \<= 1e-10, e.g. where the
  frontier saturates against the bounds) are dropped as part of the
  efficient-branch filter.
- V2-M3: in `plot_allocation(ucits=)` issuers are “above” when total \>
  `single` (strict) and the subtitle uses `ucits@aggregate` as the
  limit; with ucits, `min_weight` applies to issuer totals.
  [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md)
  appends ” \#k” to repeated constraint classes so each gets its own
  row.
  [`plot_spectrum()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_spectrum.md)
  always uses all three
  [`cov_estimate()`](https://albertobergamo.github.io/ucitsfolio/reference/cov_estimate.md)
  methods.
- V2-M4: weekly returns are simple returns of adjusted prices at the
  last trading day of each ISO week (no quantmod). The UCITS optima sit
  exactly on the 10% and 40% limits, so the post-drift check in
  [`backtest()`](https://albertobergamo.github.io/ucitsfolio/reference/backtest.md)
  flags a breach in every period; reported as is in the article, `R/`
  not changed.
- V2-M5: version 0.2.0;
  [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md)
  tiles span the spacing between periods (no stripes); home page,
  README, pkgdown theme and CI added. `docs/` is not tracked.
- V2-M5a: `sim_assets` was re-saved so its S4 class records the package
  name ucitsfolio (values unchanged); `man/figures/frontier.png` and one
  article figure were regenerated by the precompile run.
- V2-M5b:
  [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md)
  draws tiles on the period index (dates label the axis), so uneven date
  spacing leaves no gaps. Article: opening, sector table, long-only
  estimator comparison, window spectrum, summary of findings. Only the
  README buffer table header was renamed (“Periods with a breach”); the
  article table keeps its own headers.
- V2-M6:
  [`returns_from_prices()`](https://albertobergamo.github.io/ucitsfolio/reference/returns_from_prices.md)
  reproduces the article’s weekly-return code exactly (checked with
  [`identical()`](https://rdrr.io/r/base/identical.html) on the cached
  prices). The report guard for `rule = "ucits"` uses the buffered
  limits; the Equal weight benchmark in the report is also logged
  against the legal limits. The template calls the internal
  `ucitsfolio:::check_ucits_feasible()`.
- V2-M6b: `buffer` in
  [`portfolio_report()`](https://albertobergamo.github.io/ucitsfolio/reference/portfolio_report.md)
  also tightens `max_weight` for `rule = "box"`. The report template
  uses the flatly theme with folded code and a `title` parameter.
  [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md)
  labels dated axes by year;
  [`plot_spectrum()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_spectrum.md)
  uses integer rank breaks and plain-number eigenvalue labels.
