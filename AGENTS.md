# ucitsfolio — agent rules
Goal: turn legacy/ (exam toolkit: S4 classes Asset/Portfolio/Strategy, quadprog mean-variance, tidyquant data, backtest, ggplot2) into an installable R package passing R CMD check with 0 errors, 0 warnings.
- Work only inside this repo. legacy/ is read-only reference and listed in .Rbuildignore.
- One milestone per task; stop at its DONE line. Commit "M<n>: <summary>". Never push, never add remotes.
- Imports: methods, stats, quadprog only. Suggests: testthat (>= 3.0.0), tidyquant, ggplot2, ggrepel, knitr, rmarkdown. Nothing else without asking.
- No network in tests, examples or evaluated vignette chunks (use \dontrun / eval = FALSE).
- S4 classes with validity methods; roxygen2 docs with a runnable example for every export; snake_case; no global state.
- Every function returning weights checks sum = 1 (tol 1e-8) and the active constraints; tests verify it.
- Ambiguity: pick the simplest option, log it in NEWS.md under "Decisions", continue.
- Before finishing: _R_CHECK_SYSTEM_CLOCK_=0 Rscript -e 'devtools::document(); devtools::test(); devtools::check(document = FALSE, error_on = "warning")'
- Final report: max 10 lines — what works, what is untested, decisions.
