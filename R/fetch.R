#' Simple returns from a price table
#'
#' Converts long-format adjusted prices into a matrix of simple returns. For
#' each symbol the last observation of each period (ISO week, calendar month
#' or day) is kept and returns are computed between consecutive periods. Rows
#' with a missing return for any symbol are dropped (a message reports how
#' many).
#'
#' @param prices A data frame with columns `symbol`, `date` (coercible to
#'   `Date`) and `adjusted` (adjusted price), as returned by
#'   `tidyquant::tq_get()`.
#' @param period `"weekly"` (ISO weeks), `"monthly"` or `"daily"`.
#' @return A T x N numeric matrix of simple returns. Row names are the ISO date
#'   (`YYYY-MM-DD`) of the last observation of each period; columns follow the
#'   order in which the symbols first appear in `prices`.
#' @seealso [fetch_returns()]
#' @examples
#' d <- seq(as.Date("2024-01-01"), by = "day", length.out = 60)
#' d <- d[!format(d, "%u") %in% c("6", "7")]
#' prices <- rbind(
#'   data.frame(symbol = "A", date = d, adjusted = 100 * cumprod(rep(1.001, length(d)))),
#'   data.frame(symbol = "B", date = d, adjusted = 50 * cumprod(rep(1.002, length(d)))))
#' round(head(returns_from_prices(prices, "weekly"), 3), 4)
#' @export
returns_from_prices <- function(prices, period = c("weekly", "monthly", "daily")) {
  period <- match.arg(period)
  need <- c("symbol", "date", "adjusted")
  if (!is.data.frame(prices) || !all(need %in% names(prices)))
    stop("prices must be a data frame with columns symbol, date and adjusted",
         call. = FALSE)
  if (nrow(prices) == 0) stop("prices has no rows", call. = FALSE)
  d <- as.Date(prices$date)
  if (anyNA(d)) stop("prices$date must be coercible to Date", call. = FALSE)
  sym <- as.character(prices$symbol)
  key <- switch(period, weekly = format(d, "%G-%V"), monthly = format(d, "%Y-%m"),
                daily = format(d))
  df <- data.frame(symbol = sym, date = d, adjusted = as.numeric(prices$adjusted),
                   key = key, stringsAsFactors = FALSE)
  df <- df[order(df$symbol, df$date), ]
  df <- df[!duplicated(df[c("symbol", "key")], fromLast = TRUE), ]
  px <- tapply(df$adjusted, list(df$key, df$symbol), c)[, unique(sym), drop = FALSE]
  when <- tapply(as.character(df$date), df$key, max)
  px <- px[order(rownames(px)), , drop = FALSE]
  if (nrow(px) < 2) stop("need prices in at least two periods", call. = FALSE)
  r <- px[-1, , drop = FALSE] / px[-nrow(px), , drop = FALSE] - 1
  rownames(r) <- when[rownames(px)][-1]
  ok <- stats::complete.cases(r)
  message(sum(!ok), " of ", nrow(r), " rows dropped (incomplete).")
  r <- r[ok, , drop = FALSE]
  if (nrow(r) == 0) stop("no complete rows of returns", call. = FALSE)
  r <- r[order(rownames(r)), , drop = FALSE]
  matrix(as.numeric(r), nrow(r), ncol(r), dimnames = list(rownames(r), unique(sym)))
}

#' Download prices and compute returns
#'
#' Downloads adjusted prices with `tidyquant::tq_get()` (Yahoo Finance) and
#' converts them with [returns_from_prices()]. Requires an internet connection
#' and the \pkg{tidyquant} package.
#'
#' @param tickers Character vector of ticker symbols.
#' @param from,to Start and end date (anything `as.Date()` accepts).
#' @param period `"weekly"`, `"monthly"` or `"daily"`.
#' @return A T x N matrix of simple returns, see [returns_from_prices()].
#' @seealso [portfolio_report()]
#' @examples
#' if (interactive() && requireNamespace("tidyquant", quietly = TRUE)) {
#' r <- fetch_returns(c("AAPL", "MSFT", "JPM", "XOM"), from = "2020-01-01")
#' dim(r)
#' }
#' @export
fetch_returns <- function(tickers, from, to = Sys.Date(),
                          period = c("weekly", "monthly", "daily")) {
  period <- match.arg(period)
  if (!is.character(tickers) || length(tickers) == 0 || anyNA(tickers) ||
      anyDuplicated(tickers))
    stop("tickers must be a character vector of distinct symbols", call. = FALSE)
  if (!requireNamespace("tidyquant", quietly = TRUE))
    stop("Package 'tidyquant' is required to download prices; install it with ",
         "install.packages(\"tidyquant\").", call. = FALSE)
  px <- tidyquant::tq_get(tickers, get = "stock.prices", from = from,
                          to = as.Date(to))
  got <- if (is.null(px) || nrow(px) == 0) character() else unique(px$symbol)
  miss <- setdiff(tickers, got)
  if (length(miss))
    stop("no data returned for: ", paste(miss, collapse = ", "), call. = FALSE)
  px <- px[px$symbol %in% tickers, c("symbol", "date", "adjusted")]
  px$symbol <- factor(px$symbol, levels = tickers)
  px <- px[order(px$symbol), ]
  px$symbol <- as.character(px$symbol)
  returns_from_prices(as.data.frame(px), period)
}
