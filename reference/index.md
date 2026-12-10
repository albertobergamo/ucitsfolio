# Package index

## Classes

- [`Asset()`](https://albertobergamo.github.io/ucitsfolio/reference/Asset.md)
  : Create an Asset
- [`Portfolio()`](https://albertobergamo.github.io/ucitsfolio/reference/Portfolio.md)
  : Create a Portfolio
- [`Strategy()`](https://albertobergamo.github.io/ucitsfolio/reference/Strategy.md)
  : Create a Strategy
- [`show(`*`<Asset>`*`)`](https://albertobergamo.github.io/ucitsfolio/reference/Asset-class.md)
  : Asset class
- [`show(`*`<Portfolio>`*`)`](https://albertobergamo.github.io/ucitsfolio/reference/Portfolio-class.md)
  : Portfolio class
- [`show(`*`<Strategy>`*`)`](https://albertobergamo.github.io/ucitsfolio/reference/Strategy-class.md)
  : Strategy class

## Constraints

- [`LongOnly()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
  [`FullInvestment()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
  [`BoxConstraint()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
  [`GroupCap()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
  [`Ucits51040()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md)
  : Constraint constructors
- [`Constraint-class`](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  [`LongOnly-class`](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  [`FullInvestment-class`](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  [`BoxConstraint-class`](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  [`GroupCap-class`](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  [`Ucits51040-class`](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
  : Constraint classes
- [`is_satisfied()`](https://albertobergamo.github.io/ucitsfolio/reference/is_satisfied.md)
  : Check whether weights satisfy a constraint
- [`check_ucits_feasible()`](https://albertobergamo.github.io/ucitsfolio/reference/check_ucits_feasible.md)
  : Check whether issuers can hold a fully invested UCITS portfolio

## Covariance

- [`cov_estimate()`](https://albertobergamo.github.io/ucitsfolio/reference/cov_estimate.md)
  : Estimate a covariance matrix

## Optimisation

- [`optimise_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/optimise_weights.md)
  : Constrained portfolio optimisation
- [`efficient_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/efficient_frontier.md)
  : Constrained efficient frontier

## Backtest

- [`backtest()`](https://albertobergamo.github.io/ucitsfolio/reference/backtest.md)
  : Rolling-window backtest
- [`show(`*`<BacktestResult>`*`)`](https://albertobergamo.github.io/ucitsfolio/reference/BacktestResult-class.md)
  [`summary(`*`<BacktestResult>`*`)`](https://albertobergamo.github.io/ucitsfolio/reference/BacktestResult-class.md)
  : BacktestResult class
- [`var_historical()`](https://albertobergamo.github.io/ucitsfolio/reference/var_historical.md)
  [`cvar_historical()`](https://albertobergamo.github.io/ucitsfolio/reference/var_historical.md)
  : Historical Value-at-Risk and Conditional VaR

## Plots

- [`plot_frontier()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_frontier.md)
  : Plot constrained efficient frontiers
- [`plot_weights()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_weights.md)
  : Plot weights over time
- [`plot_drawdown()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_drawdown.md)
  : Plot drawdown
- [`plot_allocation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_allocation.md)
  : Plot a weight allocation
- [`plot_performance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_performance.md)
  : Plot growth of 1
- [`plot_correlation()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_correlation.md)
  : Plot a correlation heatmap
- [`plot_compliance()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_compliance.md)
  : Plot constraint compliance over a backtest
- [`plot_spectrum()`](https://albertobergamo.github.io/ucitsfolio/reference/plot_spectrum.md)
  : Plot the eigenvalue spectrum of covariance estimators

## Data and reports

- [`returns_from_prices()`](https://albertobergamo.github.io/ucitsfolio/reference/returns_from_prices.md)
  : Simple returns from a price table
- [`fetch_returns()`](https://albertobergamo.github.io/ucitsfolio/reference/fetch_returns.md)
  : Download prices and compute returns
- [`portfolio_report()`](https://albertobergamo.github.io/ucitsfolio/reference/portfolio_report.md)
  : Render a parameterised portfolio report

## Data

- [`sim_returns`](https://albertobergamo.github.io/ucitsfolio/reference/sim_returns.md)
  : Simulated weekly returns
- [`sim_assets`](https://albertobergamo.github.io/ucitsfolio/reference/sim_assets.md)
  : Simulated asset universe
