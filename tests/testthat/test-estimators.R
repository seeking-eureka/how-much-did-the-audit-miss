test_that("the seven counts reproduce every published total", {
  expect_no_error(check_transcription(overlaps))
  broken <- overlaps
  broken$r1[1] <- broken$r1[1] + 1
  expect_error(check_transcription(broken), "published totals")
})

test_that("point estimates match the reference table", {
  d <- inner_join(estimate_all(V), reference("estimates"),
                  by = join_by(model, estimator), suffix = c("", "_ref"))
  expect_equal(nrow(d), nrow(reference("estimates")))
  bb <- d$estimator == "beta_binomial"
  expect_true(all(abs(d$N_hat - d$N_hat_ref)[bb] <= 0.05))
  expect_true(all(abs(d$N_hat - d$N_hat_ref)[!bb] < 0.0005))
})

test_that("the first three estimators agree with Rcapture", {
  for (m in names(V)) {
    X <- cbind(H, V[[m]])
    a <- suppressWarnings(Rcapture::closedp.t(X, dfreq = TRUE))$results
    expect_equal(est_equal_catch(V[[m]]), unname(a["Mt", "abundance"]), tolerance = 1e-5)
    expect_equal(est_darroch(V[[m]]), unname(a["Mth Darroch", "abundance"]), tolerance = 1e-5)
    f <- freqs(V[[m]])
    b <- suppressWarnings(Rcapture::closedp.0(cbind(1:3, f), dfreq = TRUE, dtype = "nbcap", t = 3))$results
    expect_equal(est_chao(V[[m]]), unname(b["Mh Chao (LB)", "abundance"]), tolerance = 1e-5)
  }
})

test_that("equal-chance estimator recovers the total on exact equal-chance data", {
  p <- c(0.3, 0.4, 0.5)
  N <- 1000
  cells <- apply(H, 1, \(h) N * prod(ifelse(h == 1, p, 1 - p)))
  expect_equal(est_equal_catch(cells), N, tolerance = 1e-6)
})

test_that("Chao is NA when nothing was found exactly twice", {
  expect_true(is.na(est_chao(c(5, 5, 5, 0, 0, 0, 10))))
})

test_that("the estimators never see the true total", {
  other <- modifyList(params, list(true_total = params$true_total + 100,
                                   bootstrap_reps = 50, sim_reps = 2))
  base <- modifyList(params, list(bootstrap_reps = 50, sim_reps = 2))
  a <- build_results(base, overlaps)
  b <- build_results(other, overlaps)
  expect_equal(a$estimates[c("N_hat", "lo", "hi")], b$estimates[c("N_hat", "lo", "hi")])
  expect_true(all(b$estimates$actual_coverage < a$estimates$actual_coverage))
})
