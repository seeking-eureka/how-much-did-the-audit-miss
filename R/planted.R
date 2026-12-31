# Planted-flaw check. A random m of the true_total flaws is the control set;
# the number found is hypergeometric, so everything here is exact.

# One-sided lower confidence bound on coverage after finding x of m planted flaws
lower_bound <- function(x, m, confidence) {
  ifelse(x == 0, 0, qbeta(1 - confidence, x, m - x + 1))
}

# Lowest number found that passes; NA when even m of m does not pass
pass_mark <- function(m, target, confidence) {
  x <- 0:m
  ok <- x[lower_bound(x, m, confidence) >= target]
  if (length(ok)) min(ok) else NA_integer_
}

# Chance of passing when true coverage is `truth` (binomial)
p_pass <- function(m, target, truth, confidence) {
  x <- pass_mark(m, target, confidence)
  if (is.na(x)) return(rep(0, length(truth)))
  1 - pbinom(x - 1, m, truth)
}

# Chance that a check of an audit with `found` of true_total flaws passes (hypergeometric)
p_pass_audit <- function(found, true_total, m, target, confidence) {
  x <- 0:m
  sum(dhyper(x, found, true_total - found, m)[lower_bound(x, m, confidence) >= target])
}

# What a check reads when planted flaws have `odds_ratio` times the odds of real ones
planted_reads <- function(actual, odds_ratio) {
  o <- odds_ratio * actual / (1 - actual)
  o / (1 + o)
}

# Share of sign-offs, per model, for each rule and target. All four audits are
# below every target, so every sign-off is a wrong one.
signoff_by_model <- function(est, V, targets, true_total, m, confidence, last_run_threshold) {
  purrr::imap(V, \(v, model) {
    e <- est[est$model == model, ]
    D <- sum(v)
    by_target <- purrr::map(targets, \(t) {
      tibble::tibble(
        model = model,
        rule = c(e$estimator, "planted"),
        target = t,
        p_sign_off = c(as.numeric(!is.na(e$hi_one_sided) & D / e$hi_one_sided >= t),
                       p_pass_audit(D, true_total, m, t, confidence)),
        p_sign_off_point = c(as.numeric(!is.na(e$claimed_coverage) & e$claimed_coverage >= t),
                             p_pass_audit(D, true_total, m, t, confidence))
      )
    }) |>
      purrr::list_rbind()
    # Average over which of the three runs comes last; this rule has no target
    last <- tibble::tibble(model = model, rule = "few_new_in_last_run", target = NA_real_,
                           p_sign_off = mean(v[1:3] / D < last_run_threshold)) |>
      dplyr::mutate(p_sign_off_point = p_sign_off)
    dplyr::bind_rows(by_target, last)
  }) |>
    purrr::list_rbind()
}
