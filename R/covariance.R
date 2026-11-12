#' Estimate a covariance matrix
#'
#' @param returns A T x N numeric matrix of returns (rows = periods).
#' @param method One of
#'   * `"sample"`: the sample covariance (denominator T - 1);
#'   * `"ledoit_wolf"`: Ledoit and Wolf (2004) shrinkage towards a scaled
#'     identity with the analytic shrinkage intensity (computed on the
#'     1/T-normalised sample covariance);
#'   * `"rmt_clip"`: random-matrix-theory eigenvalue clipping of the
#'     correlation matrix (Laloux et al., 1999). With q = N / T, eigenvalues
#'     below `(1 + sqrt(q))^2` are replaced by their mean (trace preserved),
#'     the matrix is rebuilt, rescaled to unit diagonal and mapped back with
#'     the sample standard deviations.
#' @return An N x N symmetric covariance matrix. For `"rmt_clip"` it carries
#'   the attribute `"eigen_clipped"`: the N eigenvalues of the clipped
#'   correlation matrix (before rescaling to unit diagonal), which sum to N.
#' @examples
#' set.seed(1)
#' x <- matrix(rnorm(30 * 50), 30, 50)  # T < N
#' s <- cov_estimate(x, "ledoit_wolf")
#' min(eigen(s, symmetric = TRUE)$values) > 0
#' @export
cov_estimate <- function(returns, method = c("sample", "ledoit_wolf", "rmt_clip")) {
  method <- match.arg(method)
  if (!is.matrix(returns) || !is.numeric(returns))
    stop("returns must be a numeric matrix (T x N)", call. = FALSE)
  if (anyNA(returns) || !all(is.finite(returns)))
    stop("returns must not contain NA, NaN or infinite values", call. = FALSE)
  if (nrow(returns) < 2) stop("returns needs at least 2 rows", call. = FALSE)
  switch(method,
    sample      = stats::cov(returns),
    ledoit_wolf = cov_ledoit_wolf(returns),
    rmt_clip    = cov_rmt_clip(returns))
}

cov_ledoit_wolf <- function(x) {
  n_obs <- nrow(x); p <- ncol(x)
  x <- sweep(x, 2, colMeans(x))
  s <- crossprod(x) / n_obs
  m <- sum(diag(s)) / p
  d2 <- sum((s - m * diag(p))^2) / p
  # b2bar = (1/T^2) sum_t ||x_t x_t' - S||_F^2 / p
  xsx <- rowSums((x %*% s) * x)
  fro <- (rowSums(x^2))^2 - 2 * xsx + sum(s^2)
  b2bar <- sum(fro) / n_obs^2 / p
  b2 <- min(b2bar, d2)
  out <- if (d2 <= 0) s else (b2 / d2) * m * diag(p) + ((d2 - b2) / d2) * s
  out <- (out + t(out)) / 2
  dimnames(out) <- list(colnames(x), colnames(x))
  out
}

cov_rmt_clip <- function(x) {
  n_obs <- nrow(x); p <- ncol(x)
  sds <- apply(x, 2, stats::sd)
  if (any(sds <= 0)) stop("returns has a constant column", call. = FALSE)
  e <- eigen(stats::cor(x), symmetric = TRUE)
  lambda_plus <- (1 + sqrt(p / n_obs))^2
  vals <- e$values
  low <- vals < lambda_plus
  if (any(low)) vals[low] <- mean(vals[low])
  eigen_clipped <- vals
  cl <- e$vectors %*% (vals * t(e$vectors))
  d <- sqrt(diag(cl))
  cl <- cl / outer(d, d)
  out <- cl * outer(sds, sds)
  out <- (out + t(out)) / 2
  dimnames(out) <- list(colnames(x), colnames(x))
  attr(out, "eigen_clipped") <- eigen_clipped
  out
}
