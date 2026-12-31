# Loaded by every page: packages, saved results, plot theme and formatting helpers.
suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
})

source("R/estimators.R")
params <- read_params()

result_names <- c("basic", "estimates", "mth_variants", "blind_spot", "pass_marks",
                  "pass_examples", "pass_curve", "planted_bias", "signoff_by_model",
                  "signoff_rules", "simulation", "jackknife", "grouping",
                  "signoff_simulation")
res <- purrr::set_names(result_names) |>
  purrr::map(\(n) readr::read_csv(file.path("results", paste0(n, ".csv")), show_col_types = FALSE))

MODELS <- res$basic$model
METHOD_LABELS <- c(
  equal_catch = "Every flaw equally easy to find",
  chao = "Chao lower bound",
  darroch = "Some flaws harder (log-linear)",
  beta_binomial = "Some flaws harder (beta spread)"
)

ACCENT <- "#0166CC"
INK <- "#333333"
MUTED <- "#8A8A8A"

# Figures are 5.6 in wide and capped at 560 px on screen (theme.scss), so this
# size appears at about 14 px, the same as the tables
PLOT_PT <- 10
LABEL_SIZE <- PLOT_PT / ggplot2::.pt

theme_set(
  theme_minimal(base_size = 12) +
    theme(panel.grid.minor = element_blank(),
          axis.text = element_text(size = PLOT_PT),
          axis.title = element_text(size = PLOT_PT),
          legend.text = element_text(size = PLOT_PT),
          legend.title = element_text(size = PLOT_PT),
          strip.text.y = element_text(size = PLOT_PT, face = "bold"),
          plot.title.position = "plot",
          legend.position = "bottom",
          strip.text.x = element_text(size = PLOT_PT, face = "bold", hjust = 0))
)

pct <- function(x, digits = 0) paste0(formatC(100 * x, format = "f", digits = digits), "%")
num <- function(x, digits = 0) formatC(x, format = "f", digits = digits, big.mark = ",")
span <- function(x, f = num) paste0(f(min(x)), "–", f(max(x)))
pct_span <- function(x) paste0(round(100 * min(x)), "–", pct(max(x)))

gt_house <- function(x) {
  gt::gt(x) |>
    gt::tab_options(table.font.size = gt::px(14), table.width = gt::pct(100),
                    column_labels.font.weight = "bold", data_row.padding = gt::px(4))
}

est_of <- function(name) res$estimates |> filter(estimator %in% name)

# Headline values quoted in more than one place
key <- list(
  actual = res$basic$actual_coverage,
  common = est_of(c("equal_catch", "chao"))$claimed_coverage,
  harder = est_of(c("darroch", "beta_binomial"))$claimed_coverage,
  others = res$basic$missed_found_by_others_min
)
# "At least" figure is rounded down, never up
key$common_floor <- paste0(floor(100 * min(key$common)), "%")
