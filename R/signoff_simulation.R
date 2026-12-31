# Simulated sign-off: does each rule approve good audits and reject weak ones?
# Three runs; every rule must clear a one-sided lower bound on coverage.
run_signoff_simulation <- function(cases, true_total, target, planted, confidence,
                                   reps, boot_reps, nodes, seed) {
  set.seed(seed)
  gh <- gauss_hermite(nodes)
  estimators <- list(chao = est_chao, beta_binomial = beta_binomial_closed)
  mark <- pass_mark(planted, target, confidence)
  key <- H %*% c(1, 2, 4)
  purrr::map(seq_len(nrow(cases)), \(i) {
    g <- cases[i, ]
    # Centre chosen so that reachable flaws are found with chance g$reachable_coverage
    mu <- uniroot(\(u) sum(gh$w * (1 - (1 - plogis(u + g$spread * gh$z))^3)) - g$reachable_coverage,
                  c(-20, 20))$root
    z <- replicate(reps, {
      p <- plogis(mu + g$spread * rnorm(true_total)) * (runif(true_total) >= g$blind)
      Y <- matrix(runif(true_total * 3) < p, true_total)
      code <- as.vector(Y %*% c(1, 2, 4))
      v <- purrr::map_dbl(key, \(k) sum(code == k))
      D <- sum(v)
      pass <- purrr::map_dbl(estimators, \(f) {
        N <- f(v)
        if (!is.finite(N)) return(0)
        X <- rmultinom(boot_reps, round(N), c(v, max(round(N) - D, 0)))[1:7, ]
        hi <- quantile(apply(X, 2, f), confidence, na.rm = TRUE, type = 1)[[1]]
        as.numeric(D / hi >= target)
      })
      c(actual = D / true_total, pass, planted = 1 - phyper(mark - 1, D, true_total - D, planted))
    })
    dplyr::bind_cols(g, tibble::as_tibble_row(rowMeans(z)))
  }) |>
    purrr::list_rbind()
}
