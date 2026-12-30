# Reference prototype for "How Much Did the Audit Miss?" (base R only).
# Run: Rscript reference_prototype.R   -> writes reference/*.csv
# Input: seven overlap counts per model, transcribed from Figures 7 and 12 of
# arXiv:2612.18102. 501 = planted flaws. No model calls, no downloads.
SEED <- 20261230L; TRUTH <- 501L; POOL <- 400L  # 79.8% of 501, all 9 models
dir.create("reference", showWarnings = FALSE)
V <- rbind(`GLM-5.4` = c(31,35,24,40,25,23,107), Hy4 = c(24,24,30,20,42,26,111),
           `GLM-5.3` = c(31,22,26,14,52,26,99), `Qwen4-Max` = c(19,29,25,30,20,23,81))
colnames(V) <- c("r1","r2","r3","r12","r13","r23","r123")
H <- rbind(c(1,0,0),c(0,1,0),c(0,0,1),c(1,1,0),c(1,0,1),c(0,1,1),c(1,1,1))
out <- function(x, f) { write.csv(x, file.path("reference", f), row.names = FALSE); cat("\n==", f, "\n"); print(x, digits = 5) }

freqs <- function(v) c(sum(v[1:3]), sum(v[4:6]), v[[7]])
# --- estimators: each takes the 7 counts and returns estimated total flaws ----
est_mt <- function(v) {                       # equal-catchability, run-specific rates
  D <- sum(v); n <- as.vector(v %*% H)
  if (sum(n) <= D) return(NA_real_)
  g <- function(N) (1 - D/N) - prod(1 - n/N)
  hi <- D * 2; while (g(hi) < 0 && hi < 1e7) hi <- hi * 2
  if (hi >= 1e7) return(NA_real_)
  uniroot(g, c(D + 1e-7, hi), tol = 1e-9)$root
}
est_chao <- function(v) { f <- freqs(v); if (f[2] == 0) NA_real_ else sum(v) + (2/3) * f[1]^2 / (2 * f[2]) }
est_darroch <- function(v) {                  # log-linear, varying catchability
  k <- rowSums(H); d <- data.frame(y = as.vector(v), H, h = k*(k-1)/2)
  m <- suppressWarnings(glm(y ~ X1 + X2 + X3 + h, poisson, d))
  sum(v) + exp(coef(m)[[1]])
}
dbb <- function(k, n, a, b) choose(n, k) * beta(k + a, n - k + b) / beta(a, b)
fit_bb <- function(v) {                       # beta-binomial, zero-truncated ML
  f <- freqs(v)
  nll <- function(p) { q <- dbb(0:3, 3, exp(p[1]), exp(p[2]))
    if (any(!is.finite(q)) || q[1] >= 1 - 1e-12) return(1e10)
    -sum(f * log(q[2:4] / (1 - q[1]))) }
  o <- optim(c(0, 0), nll, control = list(reltol = 1e-13, maxit = 5000))
  o <- optim(o$par, nll, control = list(reltol = 1e-13, maxit = 5000))
  a <- exp(o$par[1]); b <- exp(o$par[2]); q <- dbb(0:3, 3, a, b)
  c(a = a, b = b, N = sum(f)/(1 - q[1]), nll = o$value)
}
est_bb <- function(v) fit_bb(v)[["N"]]
EST <- list(equal_catch = est_mt, chao = est_chao, darroch = est_darroch, beta_binomial = est_bb)

# --- 1. transcription checks and basic facts ----------------------------------
n <- V %*% H; F <- t(apply(V, 1, freqs)); D <- rowSums(V)
basic <- data.frame(model = rownames(V), run1 = n[,1], run2 = n[,2], run3 = n[,3], union = D,
  found_once = F[,1], found_twice = F[,2], found_all3 = F[,3], actual_coverage = D/TRUTH,
  missed = TRUTH - D, missed_but_found_by_others_min = POOL - D,
  avg_new_in_run3 = F[,1]/3, new_run3_share_of_union = F[,1]/3/D)
stopifnot(basic$union == c(285,277,270,227), basic$run1 == c(203,197,196,150),
          basic$run2 == c(205,181,161,163), basic$run3 == c(179,209,203,149))
out(basic, "basic.csv")

# --- 2. point estimates, and claimed vs actual coverage -----------------------
E <- do.call(rbind, lapply(rownames(V), function(m) do.call(rbind, lapply(names(EST), function(e) {
  N <- EST[[e]](V[m,]); data.frame(model = m, estimator = e, N_hat = N,
    claimed_coverage = D[[m]]/N, actual_coverage = D[[m]]/TRUTH,
    share_of_missed_seen = (N - D[[m]])/(TRUTH - D[[m]]), below_pool_floor = N < POOL) }))))
# --- 3. parametric bootstrap intervals (flaws treated as independent) ---------
set.seed(SEED); B <- 2000L
ci <- do.call(rbind, lapply(seq_len(nrow(E)), function(i) {
  v <- V[E$model[i],]; N <- round(E$N_hat[i])
  X <- rmultinom(B, N, c(v, N - sum(v))/N)[1:7,]
  z <- apply(X, 2, function(x) tryCatch(EST[[E$estimator[i]]](x), error = function(e) NA_real_))
  c(quantile(z, c(.025,.975), na.rm = TRUE), fail = mean(!is.finite(z))) }))
E$lo <- ci[,1]; E$hi <- ci[,2]; E$boot_fail <- ci[,3]; E$covers_truth <- E$lo <= TRUTH & E$hi >= TRUTH
out(E, "estimates.csv")

# --- 4. same fit, different totals: the counts cannot settle the answer -------
# "Blind-spot" model: some flaws have zero chance; the rest are beta-binomial.
# With 501 fixed, blind share = 1 - N_bb/501 and the fit to seen flaws is identical.
gh <- (function(n) { i <- 1:(n-1); J <- matrix(0,n,n); J[cbind(i,i+1)] <- J[cbind(i+1,i)] <- sqrt(i)
  e <- eigen(J, symmetric = TRUE); list(z = e$values, w = e$vectors[1,]^2) })(81)
q_ln <- function(mu, s) vapply(0:3, function(k) sum(gh$w * dbinom(k, 3, plogis(mu + s*gh$z))), 0)
ID <- do.call(rbind, lapply(rownames(V), function(m) {
  f <- freqs(V[m,]); bb <- fit_bb(V[m,]); sat <- -sum(f*log(f/sum(f)))
  nll <- function(p) { q <- q_ln(p[1], exp(p[2])); -sum(f*log(q[2:4]/(1-q[1]))) }
  o <- optim(c(0,0), nll, control = list(reltol = 1e-13, maxit = 5000)); q <- q_ln(o$par[1], exp(o$par[2]))
  # two classes: "blind" + equal-chance flaws do not fit; reported for contrast
  g <- optimize(function(p) -sum(f*log(dbinom(1:3,3,p)/(1-dbinom(0,3,p)))), c(.01,.99))
  data.frame(model = m, story = c("equal chance","beta-binomial","logit-normal","beta-binomial + blind spot"),
    total = c(sum(f)/(1-(1-g$minimum)^3), bb[["N"]], sum(f)/(1-q[1]), TRUTH),
    misfit_G2 = 2*c(g$objective - sat, bb[["nll"]] - sat, o$value - sat, bb[["nll"]] - sat),
    blind_share = c(0, 0, 0, 1 - bb[["N"]]/TRUTH)) }))
out(ID, "same_fit_different_totals.csv")

# --- 5. planted-flaw check: exact, using hypergeometric draws -----------------
# Pick m of the 501 flaws at random as the "control set". x are found.
# Pass only if the one-sided 95% lower bound on coverage clears the target.
lower <- function(x, m) ifelse(x == 0, 0, qbeta(.05, x, m - x + 1))
P <- do.call(rbind, lapply(rownames(V), function(m) do.call(rbind, lapply(c(10,20,30,50,100), function(k) {
  x <- 0:k; p <- dhyper(x, D[[m]], TRUTH - D[[m]], k)
  data.frame(model = m, planted = k, mean_estimate = sum(p*x/k), sd = sqrt(sum(p*(x/k)^2) - sum(p*x/k)^2),
    p_false_pass_80 = sum(p[lower(x,k) >= .8])) }))))
out(P, "planted_check.csv")
need <- data.frame(planted = c(10,14,20,30,50,100))
need$min_found_to_claim_80 <- vapply(need$planted, function(k) { x <- 0:k; ok <- x[lower(x,k) >= .8]; if (length(ok)) min(ok) else NA_integer_ }, 0L)
for (tr in c(.85,.9,.95)) need[[paste0("p_pass_if_true_", tr*100)]] <- mapply(function(k,x) if (is.na(x)) 0 else 1 - pbinom(x-1,k,tr), need$planted, need$min_found_to_claim_80)
out(need, "planted_pass_marks.csv")
# Unrepresentative controls: odds of finding a planted flaw are OR times those of a real one
bias <- expand.grid(odds_ratio = c(.5,1,2,4), actual = c(.569,.8))
bias$planted_reads <- with(bias, { o <- odds_ratio*actual/(1-actual); o/(1+o) })
out(bias, "planted_bias.csv")

# --- 6. sign-off rules on the four real cases, 80% coverage target ------------
R <- do.call(rbind, lapply(rownames(V), function(m) { e <- E[E$model == m,]; cc <- setNames(e$claimed_coverage, e$estimator)
  data.frame(model = m, rule = c("few_new_in_last_run","equal_catch","chao","darroch","beta_binomial","planted_50"),
   p_sign_off = c(mean(V[m,1:3]/D[[m]] < .10), as.numeric(cc >= .8), P$p_false_pass_80[P$model == m & P$planted == 50])) }))
RS <- aggregate(p_sign_off ~ rule, R, mean); RS <- RS[order(RS$p_sign_off),]
out(R, "signoff_by_model.csv"); out(RS, "signoff_rules.csv")

# --- 7. simulation: when does overlap mislead? ------------------------------
# 501 flaws; logit-normal catchability (spread s), plus a blind share z that no
# run can find. Mean single-run recall held at 40% overall.
set.seed(SEED); S <- 400L
chaoT <- function(k, T) { f1 <- sum(k==1); f2 <- sum(k==2); sum(k>0) + (T-1)/T*f1*(f1-1)/(2*(f2+1)) }
mtT <- function(Y) { d <- sum(rowSums(Y)>0); nn <- colSums(Y); g <- function(N) (1-d/N)-prod(1-nn/N)
  if (sum(nn) <= d) return(NA_real_); uniroot(g, c(d+1e-7, 1e6), tol = 1e-6)$root }
G <- expand.grid(spread = c(0,1,2,3), blind = c(0,.1,.2), runs = c(3,5,10))
sim <- do.call(rbind, lapply(seq_len(nrow(G)), function(i) { g <- G[i,]
  mu <- uniroot(function(u) (1-g$blind)*sum(gh$w*plogis(u + g$spread*gh$z)) - .4, c(-10,10))$root
  z <- replicate(S, { p <- plogis(mu + g$spread*rnorm(TRUTH)) * (runif(TRUTH) >= g$blind)
    Y <- matrix(runif(TRUTH*g$runs) < p, TRUTH); d <- sum(rowSums(Y)>0)
    c(d/TRUTH, d/mtT(Y), d/chaoT(rowSums(Y), g$runs)) })
  data.frame(g, actual = mean(z[1,]), claimed_equal = mean(z[2,], na.rm=TRUE), claimed_chao = mean(z[3,])) }))
sim$overstate_equal <- sim$claimed_equal - sim$actual; sim$overstate_chao <- sim$claimed_chao - sim$actual
out(sim, "simulation.csv")
