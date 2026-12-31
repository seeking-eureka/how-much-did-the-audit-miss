# Capture histories, in the order of the seven count columns (one column per run)
H <- rbind(
  c(1, 0, 0), c(0, 1, 0), c(0, 0, 1),
  c(1, 1, 0), c(1, 0, 1), c(0, 1, 1), c(1, 1, 1)
)
CELLS <- c("r1", "r2", "r3", "r12", "r13", "r23", "r123")

read_overlaps <- function(path = "data/overlaps.csv") {
  readr::read_csv(path, show_col_types = FALSE)
}

# One named vector of seven counts per model
count_list <- function(overlaps) {
  V <- as.matrix(overlaps[, CELLS])
  purrr::set_names(seq_len(nrow(V)), overlaps$model) |> purrr::map(\(i) V[i, ])
}

run_totals <- function(v) as.vector(v %*% H)

# Flaws found in exactly one, two or three runs
freqs <- function(v) c(sum(v[1:3]), sum(v[4:6]), v[[7]])

# Printed run totals and unions must be reproduced by the seven counts
check_transcription <- function(overlaps) {
  V <- count_list(overlaps)
  got <- purrr::map(V, \(v) c(run_totals(v), sum(v)))
  want <- as.matrix(overlaps[, c("run1", "run2", "run3", "union")])
  bad <- overlaps$model[purrr::map_lgl(seq_along(got), \(i) any(got[[i]] != want[i, ]))]
  if (length(bad)) stop("Counts do not reproduce published totals: ", paste(bad, collapse = ", "))
  invisible(TRUE)
}

# Every flaw equally easy to find, run-specific rates
est_equal_catch <- function(v) {
  D <- sum(v)
  n <- run_totals(v)
  if (sum(n) <= D) return(NA_real_)
  g <- function(N) (1 - D / N) - prod(1 - n / N)
  hi <- D * 2
  while (g(hi) < 0 && hi < 1e7) hi <- hi * 2
  if (hi >= 1e7) return(NA_real_)
  uniroot(g, c(D + 1e-7, hi), tol = 1e-9)$root
}

est_chao <- function(v) {
  f <- freqs(v)
  if (f[2] == 0) return(NA_real_)
  sum(v) + (2 / 3) * f[1]^2 / (2 * f[2])
}

# Log-linear model with a term for how many runs found the flaw
est_darroch <- function(v) {
  k <- rowSums(H)
  d <- data.frame(y = as.vector(v), H, h = k * (k - 1) / 2)
  m <- suppressWarnings(glm(y ~ X1 + X2 + X3 + h, family = poisson, data = d))
  if (!m$converged) return(NA_real_)
  sum(v) + exp(coef(m)[[1]])
}

dbeta_binom <- function(k, n, a, b) choose(n, k) * beta(k + a, n - k + b) / beta(a, b)

# Zero-truncated beta-binomial maximum likelihood on the frequencies
fit_beta_binomial <- function(v) {
  f <- freqs(v)
  nll <- function(p) {
    q <- dbeta_binom(0:3, 3, exp(p[1]), exp(p[2]))
    if (any(!is.finite(q)) || q[1] >= 1 - 1e-12) return(1e10)
    -sum(f * log(q[2:4] / (1 - q[1])))
  }
  ctl <- list(reltol = 1e-13, maxit = 5000)
  o <- optim(c(0, 0), nll, control = ctl)
  o <- optim(o$par, nll, control = ctl)
  a <- exp(o$par[1])
  b <- exp(o$par[2])
  N <- if (o$value >= 1e10) NA_real_ else sum(f) / (1 - dbeta_binom(0, 3, a, b))
  list(a = a, b = b, N = N, nll = o$value)
}

est_beta_binomial <- function(v) fit_beta_binomial(v)$N

# Closed form for three runs. Inf: the counts imply no finite total.
beta_binomial_closed <- function(v) {
  f <- freqs(v)
  if (any(f == 0)) return(NA_real_)
  r <- f[1 + 1] / f[1]
  s <- f[3] / f[2]
  if (3 * s <= r) return(Inf)
  b <- (r + 1) / (3 * s - r)
  a <- r * (b + 1) - 1
  if (a <= 0) return(Inf)
  sum(f) + f[1] * (b + 2) / (3 * a)
}

ESTIMATORS <- list(
  equal_catch = est_equal_catch,
  chao = est_chao,
  darroch = est_darroch,
  beta_binomial = est_beta_binomial
)

# Estimators see the counts only, never the true total
estimate_all <- function(V) {
  purrr::imap(V, \(v, m) {
    tibble::tibble(
      model = m,
      estimator = names(ESTIMATORS),
      found = sum(v),
      N_hat = purrr::map_dbl(ESTIMATORS, \(f) f(v))
    ) |>
      dplyr::mutate(claimed_coverage = found / N_hat)
  }) |>
    purrr::list_rbind()
}

# Parametric bootstrap: multinomial draws over the seven cells plus the unseen cell
bootstrap_intervals <- function(est, V, reps, confidence, seed, one_sided) {
  set.seed(seed)
  probs <- c((1 - confidence) / 2, 1 - (1 - confidence) / 2)
  ci <- purrr::map(seq_len(nrow(est)), \(i) {
    v <- V[[est$model[i]]]
    f <- ESTIMATORS[[est$estimator[i]]]
    N <- round(est$N_hat[i])
    if (is.na(N)) return(tibble::tibble(lo = NA_real_, hi = NA_real_, hi_one_sided = NA_real_, boot_fail = 1))
    X <- rmultinom(reps, N, c(v, N - sum(v)) / N)[1:7, ]
    z <- apply(X, 2, \(x) tryCatch(f(x), error = \(e) NA_real_))
    q <- quantile(z, probs, na.rm = TRUE)
    tibble::tibble(lo = q[[1]], hi = q[[2]],
                   hi_one_sided = quantile(z, one_sided, na.rm = TRUE)[[1]], boot_fail = mean(!is.finite(z)))
  }) |>
    purrr::list_rbind()
  dplyr::bind_cols(est, ci)
}

# Four published log-linear variants from Rcapture: same fit, different totals
mth_variants <- function(V) {
  keep <- c(Chao = "Mth Chao (LB)", Poisson2 = "Mth Poisson2",
            Darroch = "Mth Darroch", Gamma3.5 = "Mth Gamma3.5")
  purrr::imap(V, \(v, m) {
    fit <- suppressWarnings(Rcapture::closedp.t(cbind(H, v), dfreq = TRUE))
    res <- fit$results[keep, ]
    tibble::tibble(model = m, variant = names(keep),
                   total = unname(res[, "abundance"]),
                   deviance = unname(res[, "deviance"]),
                   df = unname(res[, "df"])) |>
      dplyr::mutate(p_value = pchisq(deviance, df, lower.tail = FALSE))
  }) |>
    purrr::list_rbind()
}

# Burnham-Overton jackknife for three runs, first and second order
jackknife <- function(V) {
  purrr::imap(V, \(v, m) {
    f <- freqs(v)
    D <- sum(v)
    tibble::tibble(model = m, order = 1:2, found = D,
                   N_hat = c(D + 2 / 3 * f[1], D + f[1] - f[2] / 6)) |>
      dplyr::mutate(claimed_coverage = found / N_hat)
  }) |>
    purrr::list_rbind()
}

# Stress test for flaws grouped in tasks: shrink the counts by a design effect,
# rerun the bootstrap, and scale the totals back up. Only for estimators whose
# totals scale with the counts.
grouping_stress <- function(V, estimators, design_effects, reps, confidence, seed, one_sided) {
  purrr::map(design_effects, \(deff) {
    small <- purrr::map(V, \(v) v / deff)
    est <- estimate_all(small) |> dplyr::filter(estimator %in% estimators)
    bootstrap_intervals(est, small, reps, confidence, seed, one_sided) |>
      dplyr::transmute(model, estimator, design_effect = deff,
                       N_hat = N_hat * deff, lo = lo * deff, hi = hi * deff)
  }) |>
    purrr::list_rbind()
}

# Share of one run's finds that also appear in another, for every ordered pair
pair_overlap <- function(v) {
  n <- run_totals(v)
  pairs <- expand.grid(of = 1:3, within = 1:3)
  pairs <- pairs[pairs$of != pairs$within, ]
  purrr::map2_dbl(pairs$of, pairs$within, \(i, j) sum(v[H[, i] == 1 & H[, j] == 1]) / n[[i]])
}

gauss_hermite <- function(n) {
  i <- seq_len(n - 1)
  J <- matrix(0, n, n)
  J[cbind(i, i + 1)] <- J[cbind(i + 1, i)] <- sqrt(i)
  e <- eigen(J, symmetric = TRUE)
  list(z = e$values, w = e$vectors[1, ]^2)
}

# Different stories about the flaws, with their fit to the seen counts.
# "Blind spot": a share of flaws can never be found. With the total fixed at
# true_total the fit is identical to the beta-binomial one.
blind_spot <- function(V, true_total, nodes) {
  gh <- gauss_hermite(nodes)
  q_logit_normal <- function(mu, s) {
    purrr::map_dbl(0:3, \(k) sum(gh$w * dbinom(k, 3, plogis(mu + s * gh$z))))
  }
  purrr::imap(V, \(v, m) {
    f <- freqs(v)
    bb <- fit_beta_binomial(v)
    saturated <- -sum(f * log(f / sum(f)))
    nll <- function(p) {
      q <- q_logit_normal(p[1], exp(p[2]))
      -sum(f * log(q[2:4] / (1 - q[1])))
    }
    o <- optim(c(0, 0), nll, control = list(reltol = 1e-13, maxit = 5000))
    q <- q_logit_normal(o$par[1], exp(o$par[2]))
    g <- optimize(\(p) -sum(f * log(dbinom(1:3, 3, p) / (1 - dbinom(0, 3, p)))), c(.01, .99))
    tibble::tibble(
      model = m,
      story = c("equal chance", "beta-binomial", "logit-normal", "beta-binomial + blind spot"),
      total = c(sum(f) / (1 - (1 - g$minimum)^3), bb$N, sum(f) / (1 - q[1]), true_total),
      misfit_G2 = 2 * c(g$objective - saturated, bb$nll - saturated,
                        o$value - saturated, bb$nll - saturated),
      blind_share = c(0, 0, 0, 1 - bb$N / true_total)
    )
  }) |>
    purrr::list_rbind()
}

# yaml returns a list, not a vector, when a sequence mixes integers and decimals
read_params <- function(path = "params.yaml") {
  yaml::read_yaml(path) |> purrr::map(\(x) if (is.list(x)) unlist(x) else x)
}
