# Estimate a covariance matrix

Estimate a covariance matrix

## Usage

``` r
cov_estimate(returns, method = c("sample", "ledoit_wolf", "rmt_clip"))
```

## Arguments

- returns:

  A T x N numeric matrix of returns (rows = periods).

- method:

  One of

  - `"sample"`: the sample covariance (denominator T - 1);

  - `"ledoit_wolf"`: Ledoit and Wolf (2004) shrinkage towards a scaled
    identity with the analytic shrinkage intensity (computed on the
    1/T-normalised sample covariance);

  - `"rmt_clip"`: random-matrix-theory eigenvalue clipping of the
    correlation matrix (Laloux et al., 1999). With q = N / T,
    eigenvalues below `(1 + sqrt(q))^2` are replaced by their mean
    (trace preserved), the matrix is rebuilt, rescaled to unit diagonal
    and mapped back with the sample standard deviations.

## Value

An N x N symmetric covariance matrix. For `"rmt_clip"` it carries the
attribute `"eigen_clipped"`: the N eigenvalues of the clipped
correlation matrix (before rescaling to unit diagonal), which sum to N.

## Examples

``` r
set.seed(1)
x <- matrix(rnorm(30 * 50), 30, 50)  # T < N
s <- cov_estimate(x, "ledoit_wolf")
min(eigen(s, symmetric = TRUE)$values) > 0
#> [1] TRUE
```
