# Rebuilds results/*.csv from data/ and params.yaml, then renders the site.
# Usage: Rscript run_all.R            (results and site)
#        Rscript run_all.R --results  (results only)
suppressPackageStartupMessages(library(dplyr))
for (f in c("R/estimators.R", "R/planted.R", "R/simulate.R",
            "R/signoff_simulation.R", "R/analysis.R")) source(f)

# In other locales the build succeeds but garbles every dash
if (!l10n_info()[["UTF-8"]]) stop("Set a UTF-8 locale first, for example LANG=C.UTF-8")

params <- read_params()
results <- build_results(params, read_overlaps())

dir.create("results", showWarnings = FALSE)
purrr::iwalk(results, \(x, n) readr::write_csv(x, file.path("results", paste0(n, ".csv"))))
message("Wrote ", length(results), " files to results/")

testthat::test_dir("tests/testthat", stop_on_failure = TRUE)

if (!"--results" %in% commandArgs(trailingOnly = TRUE)) {
  # freeze: auto does not notice changed results, so drop the frozen output first
  unlink("_freeze", recursive = TRUE)
  status <- system2("quarto", "render")
  if (status != 0) stop("quarto render failed")
}
