# Rebuilds results/*.csv from data/ and params.yaml, then renders the site.
# Usage: Rscript run_all.R            (results and site)
#        Rscript run_all.R --results  (results only)
suppressPackageStartupMessages(library(dplyr))
for (f in c("R/estimators.R", "R/planted.R", "R/simulate.R", "R/analysis.R")) source(f)

params <- read_params()
results <- build_results(params, read_overlaps())

dir.create("results", showWarnings = FALSE)
purrr::iwalk(results, \(x, n) readr::write_csv(x, file.path("results", paste0(n, ".csv"))))
message("Wrote ", length(results), " files to results/")

if (!"--results" %in% commandArgs(trailingOnly = TRUE)) {
  # freeze: auto does not notice changed results, so drop the frozen output first
  unlink("_freeze", recursive = TRUE)
  status <- system2("quarto", "render")
  if (status != 0) stop("quarto render failed")
}
