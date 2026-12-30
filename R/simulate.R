# Simulation: when does overlap mislead? Logit-normal chance of being found
# (spread), plus a blind share that no run can find.

chao_bias_corrected <- function(k, runs) {
  f1 <- sum(k == 1)
  f2 <- sum(k == 2)
  sum(k > 0) + (runs - 1) / runs * f1 * (f1 - 1) / (2 * (f2 + 1))
}

equal_catch_runs <- function(Y) {
  d <- sum(rowSums(Y) > 0)
  n <- colSums(Y)
  if (sum(n) <= d) return(NA_real_)
  g <- function(N) (1 - d / N) - prod(1 - n / N)
  uniroot(g, c(d + 1e-7, 1e6), tol = 1e-6)$root
}

run_simulation <- function(true_total, spread, blind, runs, reps, mean_recall, nodes, seed) {
  set.seed(seed)
  gh <- gauss_hermite(nodes)
  grid <- expand.grid(spread = spread, blind = blind, runs = runs)
  purrr::map(seq_len(nrow(grid)), \(i) {
    g <- grid[i, ]
    # Centre chosen so that average single-run recall equals mean_recall
    mu <- uniroot(\(u) (1 - g$blind) * sum(gh$w * plogis(u + g$spread * gh$z)) - mean_recall,
                  c(-10, 10))$root
    z <- replicate(reps, {
      p <- plogis(mu + g$spread * rnorm(true_total)) * (runif(true_total) >= g$blind)
      Y <- matrix(runif(true_total * g$runs) < p, true_total)
      d <- sum(rowSums(Y) > 0)
      c(d / true_total, d / equal_catch_runs(Y), d / chao_bias_corrected(rowSums(Y), g$runs))
    })
    dplyr::mutate(g, actual = mean(z[1, ]), claimed_equal = mean(z[2, ], na.rm = TRUE),
                  claimed_chao = mean(z[3, ]))
  }) |>
    purrr::list_rbind() |>
    dplyr::mutate(overstate_equal = claimed_equal - actual,
                  overstate_chao = claimed_chao - actual)
}
