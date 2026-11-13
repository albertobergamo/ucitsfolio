# Precompiles real-data.Rmd.orig -> real-data.Rmd (static markdown + figures).
# Needs network (tidyquant) the first time; prices are then cached in
# data-raw/cache/. Run from the package root:
#   Rscript vignettes/articles/precompile.R
stopifnot(file.exists("DESCRIPTION"))
root <- normalizePath(".")
devtools::load_all(root, quiet = TRUE)
setwd(file.path(root, "vignettes", "articles"))
knitr::opts_chunk$set(fig.path = "figures/real-data-", dpi = 150,
                      fig.width = 9, fig.height = 5.5)
env <- new.env()
knitr::knit("real-data.Rmd.orig", "real-data.Rmd", envir = env, quiet = TRUE)
ggplot2::ggsave(file.path(root, "man", "figures", "frontier.png"),
                env$p_frontier, width = 9, height = 5.5, dpi = 150)
