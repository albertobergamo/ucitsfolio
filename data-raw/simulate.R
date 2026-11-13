# Simulated data shipped with ucitsfolio. Run from the package root:
#   Rscript data-raw/simulate.R
# No market data is downloaded or shipped.
pkgload::load_all(".", quiet = TRUE)
set.seed(42)

n_t <- 260; n_a <- 32; n_f <- 3

# --- universe: 24 issuers, 8 of them hold an equity and a bond ---------------
# 8 paired issuers (equity + bond), then 8 equity-only, 2 bond-only and
# 6 commodity-only issuers: 16 equities, 10 bonds, 6 commodities.
spec <- rbind(
  data.frame(issuer = rep(sprintf("ISS%02d", 1:8), each = 2),
             asset_class = rep(c("equity", "bond"), 8)),
  data.frame(issuer = sprintf("ISS%02d", 9:16),  asset_class = "equity"),
  data.frame(issuer = sprintf("ISS%02d", 17:18), asset_class = "bond"),
  data.frame(issuer = sprintf("ISS%02d", 19:24), asset_class = "commodity")
)
prefix <- c(equity = "EQ", bond = "BD", commodity = "CM")
spec$ticker <- ave(seq_len(nrow(spec)), spec$asset_class,
                   FUN = seq_along)
spec$ticker <- sprintf("%s%02d", prefix[spec$asset_class], spec$ticker)
stopifnot(nrow(spec) == n_a, length(unique(spec$issuer)) == 24)

# --- 3-factor model: market, rates, commodity --------------------------------
f_mu <- c(0.0020, 0.0006, 0.0008)       # weekly factor means
f_sd <- c(0.024, 0.008, 0.020)          # weekly factor volatilities
f <- sapply(1:n_f, function(k) rnorm(n_t, f_mu[k], f_sd[k]))

beta <- matrix(0, n_a, n_f)
is_eq <- spec$asset_class == "equity"
is_bd <- spec$asset_class == "bond"
is_cm <- spec$asset_class == "commodity"
beta[is_eq, 1] <- runif(sum(is_eq), 0.7, 1.4)
beta[is_eq, 2] <- runif(sum(is_eq), -0.3, 0.1)
beta[is_bd, 1] <- runif(sum(is_bd), 0.0, 0.2)
beta[is_bd, 2] <- runif(sum(is_bd), 0.6, 1.2)
beta[is_cm, 1] <- runif(sum(is_cm), 0.1, 0.4)
beta[is_cm, 3] <- runif(sum(is_cm), 0.7, 1.3)

idio_sd <- ifelse(is_eq, 0.018, ifelse(is_bd, 0.004, 0.012)) *
  runif(n_a, 0.8, 1.25)
alpha <- rnorm(n_a, 0.0003, 0.0003)
eps <- sapply(seq_len(n_a), function(j) rnorm(n_t, 0, idio_sd[j]))
sim_returns <- matrix(rep(alpha, each = n_t), n_t, n_a) + f %*% t(beta) + eps
sim_returns <- pmax(sim_returns, -0.5)   # simple returns stay above -100%
dimnames(sim_returns) <- list(format(seq(as.Date("2019-01-04"), by = "week",
                                         length.out = n_t)), spec$ticker)

sim_assets <- lapply(seq_len(n_a), function(j)
  Asset(spec$ticker[j], spec$asset_class[j], spec$issuer[j]))
names(sim_assets) <- spec$ticker

save(sim_returns, file = "data/sim_returns.rda", compress = "xz", version = 2)
save(sim_assets,  file = "data/sim_assets.rda",  compress = "xz", version = 2)
