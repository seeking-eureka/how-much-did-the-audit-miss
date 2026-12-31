# Builds every result the pages show. No page computes a result of its own.

build_results <- function(params, overlaps) {
  check_transcription(overlaps)
  V <- count_list(overlaps)
  truth <- params$true_total

  basic <- purrr::imap(V, \(v, m) {
    n <- run_totals(v)
    f <- freqs(v)
    D <- sum(v)
    tibble::tibble(
      model = m, run1 = n[1], run2 = n[2], run3 = n[3], found = D,
      found_once = f[1], found_twice = f[2], found_all3 = f[3],
      actual_coverage = D / truth, missed = truth - D,
      missed_found_by_others_min = params$pooled_found - D,
      avg_new_in_last_run = f[1] / 3, new_last_run_share = f[1] / 3 / D,
      share_all3 = f[3] / D,
      pair_overlap_min = min(pair_overlap(v)), pair_overlap_max = max(pair_overlap(v))
    )
  }) |>
    purrr::list_rbind()

  estimates <- estimate_all(V) |>
    bootstrap_intervals(V, params$bootstrap_reps, params$confidence, params$seed,
                        params$signoff_confidence) |>
    dplyr::mutate(
      actual_coverage = found / truth,
      covers_truth = lo <= truth & hi >= truth,
      no_upper_limit = hi > params$unbounded_ratio * N_hat
    )

  conf <- params$signoff_confidence
  pass_marks <- expand.grid(planted = params$planted_sizes, target = params$coverage_targets) |>
    dplyr::as_tibble() |>
    dplyr::mutate(min_found = purrr::map2_int(planted, target, \(m, t) pass_mark(m, t, conf)))

  pass_examples <- expand.grid(planted = params$planted_sizes, target = params$coverage_targets,
                               truth = params$true_coverage_examples) |>
    dplyr::as_tibble() |>
    dplyr::mutate(p_pass = purrr::pmap_dbl(list(planted, target, truth),
                                           \(m, t, tr) p_pass(m, t, tr, conf)))

  pass_curve <- purrr::map(params$curve_sizes, \(m) {
    x <- seq(0, 1, 0.005)
    tibble::tibble(planted = m, truth = x, p_pass = p_pass(m, params$headline_target, x, conf))
  }) |>
    purrr::list_rbind()

  planted_bias <- expand.grid(odds_ratio = params$odds_ratios,
                              actual = params$bias_coverage_examples) |>
    dplyr::as_tibble() |>
    dplyr::mutate(planted_reads = planted_reads(actual, odds_ratio))

  signoff <- signoff_by_model(estimates, V, params$coverage_targets, truth,
                              params$rule_planted_size, conf, params$last_run_threshold)

  list(
    basic = basic,
    estimates = estimates,
    mth_variants = mth_variants(V),
    jackknife = jackknife(V),
    grouping = grouping_stress(V, c("equal_catch", "chao"), params$grouping_design_effects,
                               params$bootstrap_reps, params$confidence, params$seed,
                               params$signoff_confidence),
    blind_spot = blind_spot(V, truth, params$quadrature_nodes),
    pass_marks = pass_marks,
    pass_examples = pass_examples,
    pass_curve = pass_curve,
    planted_bias = planted_bias,
    signoff_by_model = signoff,
    signoff_rules = dplyr::summarise(signoff, dplyr::across(c(p_sign_off, p_sign_off_point), mean),
                                     .by = c(rule, target)),
    simulation = run_simulation(truth, params$sim_spread, params$sim_blind_share, params$sim_runs,
                                params$sim_reps, params$sim_mean_recall,
                                params$quadrature_nodes, params$seed),
    signoff_simulation = run_signoff_simulation(
      tibble::tibble(spread = params$signoff_sim_spread, blind = params$signoff_sim_blind,
                     reachable_coverage = params$signoff_sim_reachable),
      truth, params$headline_target, params$rule_planted_size, conf,
      params$signoff_sim_reps, params$signoff_sim_boot, params$quadrature_nodes, params$seed)
  )
}
