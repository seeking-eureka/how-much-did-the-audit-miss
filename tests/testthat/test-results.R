test_that("basic facts match exactly", {
  d <- result("basic")
  r <- reference("basic")
  expect_equal(d$found, r$union)
  expect_equal(d$missed, r$missed)
  expect_equal(d$found_once, r$found_once)
  expect_equal(d$missed_found_by_others_min, r$missed_but_found_by_others_min)
  expect_equal(d$actual_coverage, r$actual_coverage, tolerance = 1e-6)
})

test_that("interval ends are within 5% and cover the truth identically", {
  d <- inner_join(result("estimates"), reference("estimates"),
                  by = join_by(model, estimator), suffix = c("", "_ref"))
  expect_true(all(abs(d$lo / d$lo_ref - 1) <= 0.05))
  hi <- d$estimator != "beta_binomial"
  expect_true(all(abs(d$hi / d$hi_ref - 1)[hi] <= 0.05))
  expect_equal(d$covers_truth, d$covers_truth_ref)
})

test_that("variants share a deviance and match the plan's totals", {
  d <- result("mth_variants")
  expect_true(all(tapply(d$deviance, d$model, \(x) diff(range(x))) < 1e-4))
  gamma <- d$total[d$model == "GLM-5.4" & d$variant == "Gamma3.5"]
  expect_equal(gamma, 511.848, tolerance = 1e-5)
})

test_that("blind-spot fit is identical to the beta-binomial fit", {
  d <- inner_join(result("blind_spot"), reference("same_fit_different_totals"),
                  by = join_by(model, story), suffix = c("", "_ref"))
  expect_equal(d$total, d$total_ref, tolerance = 1e-4)
  expect_equal(d$blind_share, d$blind_share_ref, tolerance = 1e-4)
})

test_that("pass marks and bias readings match", {
  d <- result("pass_marks") |> filter(target == 0.8)
  expect_equal(d$min_found, reference("planted_pass_marks")$min_found_to_claim_80)
  expect_equal(result("planted_bias")$planted_reads, reference("planted_bias")$planted_reads,
               tolerance = 1e-6)
})

test_that("no pass is possible with 10 planted flaws at the headline target", {
  expect_true(is.na(pass_mark(10, params$headline_target, params$signoff_confidence)))
  expect_equal(p_pass(10, params$headline_target, 1, params$signoff_confidence), 0)
})

test_that("sign-off ranking at the headline target matches, ties included", {
  d <- result("signoff_rules") |>
    filter(target == params$headline_target | rule == "few_new_in_last_run") |>
    mutate(rule = ifelse(rule == "planted", "planted_50", rule)) |>
    inner_join(reference("signoff_rules"), by = join_by(rule), suffix = c("", "_ref"))
  expect_equal(nrow(d), 6)
  expect_equal(rank(round(d$p_sign_off, 3)), rank(round(d$p_sign_off_ref, 3)))
  expect_equal(d$p_sign_off, d$p_sign_off_ref, tolerance = 1e-3)
})

test_that("simulation is within 5% and the control row barely overstates", {
  d <- result("simulation")
  r <- reference("simulation")
  for (col in c("actual", "claimed_equal", "claimed_chao")) {
    expect_true(all(abs(d[[col]] / r[[col]] - 1) <= 0.05))
  }
  control <- d |> filter(spread == 0, blind == 0, runs == 3)
  expect_lt(control$overstate_equal, 0.01)
  expect_lt(control$overstate_chao, 0.01)
})
