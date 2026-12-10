#' Check whether issuers can hold a fully invested UCITS portfolio
#'
#' Checks whether `n_issuers` issuers can hold a fully invested portfolio
#' under the UCITS 5/10/40 rule with these limits. At the legal limits
#' 0.05/0.10/0.40 it needs 16 issuers.
#'
#' @param n_issuers Number of issuers.
#' @param single Threshold above which an issuer counts as large. Same
#'   meaning as `single` in [Ucits51040()].
#' @param max Maximum weight of any single issuer. Same meaning as `max`
#'   in [Ucits51040()].
#' @param aggregate Maximum summed weight of issuers above `single`. Same
#'   meaning as `aggregate` in [Ucits51040()].
#' @return `TRUE`, invisibly. Otherwise an error naming the number of
#'   issuers required.
#' @examples
#' check_ucits_feasible(16, 0.05, 0.10, 0.40)
#' try(check_ucits_feasible(10, 0.05, 0.10, 0.40))
#' @export
# Stop if the buffered 5/10/40 limits cannot be met with n_issuers issuers.
check_ucits_feasible <- function(n_issuers, single, max, aggregate) {
  n_big <- ceiling(aggregate / max - 1e-9)
  cap <- aggregate + (n_issuers - n_big) * single
  if (cap < 1 - 1e-9) {
    need <- n_big + ceiling((1 - aggregate) / single - 1e-9)
    stop("the UCITS 5/10/40 rule with these limits needs at least ", need,
         " issuers, but the universe has ", n_issuers,
         "; add issuers or use rule = \"box\"", call. = FALSE)
  }
  invisible(TRUE)
}

#' Render a parameterised portfolio report
#'
#' Renders the "Portfolio report (ucitsfolio)" R Markdown template to HTML:
#' data summary, correlation structure, in-sample frontier, allocation,
#' out-of-sample backtest against Equal weight and compliance. The same
#' template is available in RStudio under File > New File > R Markdown > From
#' Template. Requires \pkg{rmarkdown} and \pkg{ggplot2} (and \pkg{tidyquant}
#' when `tickers` is given).
#'
#' @param tickers Character vector of tickers to download with
#'   [fetch_returns()], or `NULL` to use the simulated [sim_returns] and
#'   [sim_assets] (offline).
#' @param ... Further template parameters: `issuers` (named character vector
#'   ticker -> issuer; default each ticker its own issuer), `from`, `to`,
#'   `period` (`"weekly"`, `"monthly"`, `"daily"`), `rule` (`"ucits"`,
#'   `"box"`, `"long_only"`), `max_weight` (box only), `buffer` (for `"ucits"`
#'   all limits, for `"box"` `max_weight`, are multiplied by `1 - buffer` in
#'   the optimiser; the compliance log keeps the legal limits), `title`, `objective` (`"max_sharpe"`, `"min_variance"`),
#'   `covariance` (`"ledoit_wolf"`, `"sample"`, `"rmt_clip"`), `window`,
#'   `rebalance_every` and `cost_bps`.
#' @param output_file File name of the HTML report.
#' @param output_dir Directory of the report; defaults to tempdir().
#' @return The path of the report, invisibly.
#' @examples
#' if (requireNamespace("rmarkdown", quietly = TRUE) &&
#'     requireNamespace("ggplot2", quietly = TRUE) &&
#'     rmarkdown::pandoc_available()) {
#'   \donttest{
#'     portfolio_report(rule = "box", max_weight = 0.25, output_dir = tempdir())
#'   }
#' }
#' @export
portfolio_report <- function(tickers = NULL, ..., output_file = "portfolio-report.html",
                             output_dir = tempdir()) {
  for (pkg in c("rmarkdown", "ggplot2"))
    if (!requireNamespace(pkg, quietly = TRUE))
      stop("Package '", pkg, "' is required; install it with install.packages(\"",
           pkg, "\").", call. = FALSE)
  if (!is.null(tickers) && !is.character(tickers))
    stop("tickers must be NULL or a character vector", call. = FALSE)
  tpl <- system.file("rmarkdown", "templates", "portfolio-report", "skeleton",
                     "skeleton.Rmd", package = "ucitsfolio")
  if (!nzchar(tpl)) stop("report template not found; reinstall ucitsfolio", call. = FALSE)
  params <- list(...)
  if (!is.null(tickers)) params$tickers <- tickers
  work <- tempfile("report-"); dir.create(work)
  on.exit(unlink(work, recursive = TRUE), add = TRUE)
  src <- file.path(work, "report.Rmd")
  file.copy(tpl, src)
  dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)
  out <- rmarkdown::render(src, params = params, output_file = output_file,
                           output_dir = normalizePath(output_dir),
                           envir = new.env(parent = globalenv()), quiet = TRUE)
  invisible(out)
}
