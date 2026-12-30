# Development Plan: How Much Did the Audit Miss?

**Project type:** R Quarto website, four pages
**Readers:** CISOs and board members (main page); technical reviewers (methods page)
**Version:** 1.0, December 30, 2026
**Companion file:** `reference_prototype.R` (base R; tested on R 4.5.2; runs in under 30 seconds)

## 1. Brief for the coding agent

Build a complete study from published numbers. It needs **no AI model runs, no API keys, no paid services and no benchmark download**.

**Problem.** A security team runs the same AI code audit three times. It uses the overlap between runs to estimate how many flaws are left, and the answer is "very few". Is that a safe conclusion?

**Test.** CyberPlayground planted 501 known flaws in real codebases and published how the findings of three repeat audits overlap, for four AI models ([paper, Figures 7 and 12](https://arxiv.org/abs/2612.18102)). We apply standard "how many are left?" estimators to those overlaps, then compare the answers with the known total.

**Answer the prototype supports.** After three runs, the two common estimators say the audits found 90–97% of the flaws. They actually found 45–57%. Overlap between repeat audits is not proof of coverage. Do not say the runs "agreed": fewer than half of the flaws each model found turned up in all three runs.

**What the board should ask for instead.** A planted-flaw check: hide known flaws, run the audit, and count how many it finds.

### Rules

1. All inputs live in `config/params.yml` and `data/overlaps.csv`. No numbers typed into R functions.
2. Every number in the prose comes from a results file through inline R. No hand-typed results.
3. Do not commit, push or publish. The owner does that.
4. Do not add AI runs, new data sources, dollar losses or extra pages.
5. If a stop point in Section 9 is triggered, stop and report. Do not tune the analysis to recover the expected result.

### Settled decisions

| Decision | Choice |
|---|---|
| Language | R only |
| Scope | Published three-run results for four models; complete as it stands |
| Coverage target for sign-off | 80%, shown alongside 70% and 90% |
| Meaning of "found" | The model proved the flaw with a working exploit, as scored by the benchmark |
| Dollar figures | None; the data does not support them |
| Random seed | 20261230 |

## 2. Claims

### The site may say

- In all four cases, equal-chance and Chao estimates imply 90–97% coverage when actual coverage is 45–57%.
- Methods that allow some flaws to be harder to find get closer, but their answers depend on an assumption the data cannot check.
- For every model, other models proved at least 115–173 flaws that its own three runs missed. Those flaws were findable.
- A planted-flaw check measures coverage directly, **if** the planted flaws are as hard to find as real ones.

### The site must not say

- That AI audits in general miss about half of all flaws. These are four models on one benchmark.
- That every estimator falls short. One published variant gives 512 for GLM-5.4, above the true 501 (Section 5.3).
- That a correction factor fixes the problem. All four cases share the same 501 flaws, so any factor fitted here simply learns the number 501.
- That the study is the first to apply this method to AI audits. [VSAT](https://doi.org/10.5281/zenodo.22929082) already applies it, with a stopping rule, to AI web audits.
- That Chao's method "failed". It is designed as a [lower bound](https://cran.r-project.org/web/packages/Rcapture/refman/Rcapture.html). The error is reading it as a total.

## 3. Data

Create `data/overlaps.csv` with exactly these values. Each count is the number of planted flaws found by only that combination of runs.

```csv
model,r1,r2,r3,r12,r13,r23,r123,run1,run2,run3,union
GLM-5.4,31,35,24,40,25,23,107,203,205,179,285
Hy4,24,24,30,20,42,26,111,197,181,209,277
GLM-5.3,31,22,26,14,52,26,99,196,161,203,270
Qwen4-Max,19,29,25,30,20,23,81,150,163,149,227
```

The last four columns are the totals printed in the paper. Use them only to check the first seven.

`config/params.yml`:

```yaml
seed: 20261230
true_total: 501
pooled_found: 400        # 79.8% of 501, found by at least one of nine models
bootstrap_reps: 2000
sim_reps: 400
sim_mean_recall: 0.40
sim_spread: [0, 1, 2, 3]
sim_blind_share: [0, 0.10, 0.20]
sim_runs: [3, 5, 10]
coverage_targets: [0.70, 0.80, 0.90]
planted_sizes: [10, 14, 20, 30, 50, 100]
confidence: 0.95
```

`pooled_found` is derived: the paper reports 79.8%, and 400/501 is the only whole count that rounds to it.

**Benchmark terms.** The site uses only aggregate counts from the paper. Do not include task files, flaw descriptions or code locations. If any benchmark excerpt is ever added, its canary line must stay with it.

## 4. Site and repository

| Page | Reader | Content | Limit |
|---|---|---|---|
| `index.qmd` | Board | The answer, Figure 1, three questions to ask, one limits box | 500 words |
| `evidence.qmd` | CISO | Claimed versus actual coverage, flaws others found, why the counts cannot settle it | 900 words |
| `control.qmd` | CISO | The planted-flaw check, pass marks, how it can mislead | 800 words |
| `methods.qmd` | Reviewer | Formulas, intervals, simulation, prior work, limits, session info | No limit |

```text
_quarto.yml   index.qmd   evidence.qmd   control.qmd   methods.qmd
config/params.yml          data/overlaps.csv
R/estimators.R   R/planted.R   R/simulate.R   R/figures.R
scripts/run_all.R          # writes results/*.csv; pages only read these
results/                   tests/testthat/
reference/                 # CSVs from reference_prototype.R; read-only
references.bib   README.md   QA_NOTES.md
```

**Packages:** `ggplot2`, `gt`, `yaml`, `testthat`, `knitr`, `rmarkdown`. Use `Rcapture` in tests and for the table in Section 5.3. Record versions with `renv`.

## 5. Model specification

For each model, let `D` be the flaws found at least once, `n1..n3` the totals per run, and `f1, f2, f3` the flaws found in exactly one, two or three runs. Each method estimates the total `N`. **Claimed coverage** is `D / N`. **Actual coverage** is `D / 501`.

### 5.1 Four estimators

| ID | Plain name | Definition |
|---|---|---|
| `equal_catch` | Every flaw equally easy to find | Solve `1 - D/N = (1 - n1/N)(1 - n2/N)(1 - n3/N)` for `N > D` |
| `chao` | Chao lower bound | `D + (2/3) * f1^2 / (2 * f2)` |
| `darroch` | Some flaws harder (log-linear) | Poisson `glm` of the seven counts on three run indicators plus `k(k-1)/2`, where `k` is the number of runs that found the flaw; `N = D + exp(intercept)` |
| `beta_binomial` | Some flaws harder (beta spread) | Zero-truncated beta-binomial maximum likelihood on `f1, f2, f3`; `N = D / (1 - P(0))` |

Return `NA` when a method cannot be computed. Never substitute a value silently.

### 5.2 Intervals

For each estimate, draw 2,000 multinomial samples of size `round(N)` from the seven observed cells plus the unseen cell. Refit and take the 2.5% and 97.5% points.

Two warnings belong beside every interval:

- They treat flaws as independent. Flaws are grouped in 178 tasks, so true uncertainty is probably wider.
- They cover sampling noise, not a wrong assumption about hidden flaws.

The upper end for `beta_binomial` is unstable: changing the seed moved it by up to 27%. Show it as "no useful upper limit" for GLM-5.4 and Qwen4-Max, and do not quote it.

### 5.3 Same fit, different totals

This is the central technical point. [Link (2003)](https://doi.org/10.1111/j.0006-341X.2003.00129.x) showed that reasonable models can predict essentially identical observations from populations of very different sizes. Demonstrate it in two ways:

1. **Published variants.** Run `Rcapture::closedp.t` and report the four `Mth` variants. For each AI model they fit the counts equally well (same deviance) but give different totals.
2. **Blind spot.** Suppose a share of flaws has zero chance of being found. Fixing the total at 501 gives exactly the same fit as `beta_binomial`, with blind share `1 - N_bb/501`.

Describe the blind share as "one explanation the data cannot rule out", never as a finding.

### 5.4 Planted-flaw check

Treat a random `m` of the 501 flaws as the control set. The number found, `x`, follows a hypergeometric distribution with `D` found and `501 - D` missed. This is exact and needs no simulation.

**Sign-off rule:** pass only if the one-sided 95% lower bound on coverage, `qbeta(0.05, x, m - x + 1)`, is at least the target. Use 0 when `x = 0`.

Also calculate:

- the lowest `x` that passes for each `m`;
- the chance of passing when true coverage is 85%, 90% or 95%, using the binomial distribution;
- the reading when planted flaws are easier or harder than real ones, using odds ratios of 0.5, 1, 2 and 4.

The page must say plainly that this check wins here partly **by construction**: the control flaws are a random draw from the flaws being estimated. In practice, representativeness is the hard part, as [early error-seeding experiments](https://ntrs.nasa.gov/api/citations/19860020890/downloads/19860020890.pdf) discuss.

### 5.5 Sign-off comparison

Apply six rules at each coverage target: the four estimators, a 50-flaw planted check, and "the last run added under 10% new flaws". For the last rule, average over which of the three runs comes last. It has no coverage target, so report it once.

All four audits are below every target, so any sign-off is wrong. Report the average share of wrong sign-offs, and pair it with the planted check's chance of passing a good audit. A rule that never passes anything would otherwise look perfect.

### 5.6 Simulation: when does overlap mislead?

Create 501 flaws whose chance of being found follows a logit-normal distribution with spread `s`. Give a share `z` zero chance. Set the centre so average single-run recall is 40%. Run all 36 combinations in `params.yml`, 400 times each.

Compare actual coverage with the coverage claimed by `equal_catch` and by the bias-corrected Chao estimator, `D + ((T-1)/T) * f1(f1-1) / (2(f2+1))`, where `T` is the number of runs. Label all results as simulated.

## 6. Reference values

Run `Rscript reference_prototype.R` from its own folder to regenerate the full CSVs.

### 6.1 Basic facts

| Model | Found | Missed | Actual coverage | Found once / twice / all three | Missed, but proved by another model (minimum) | New in last run, average |
|---|---:|---:|---:|---:|---:|---:|
| GLM-5.4 | 285 | 216 | 0.569 | 90 / 88 / 107 | 115 | 30.000 (10.5%) |
| Hy4 | 277 | 224 | 0.553 | 78 / 88 / 111 | 123 | 26.000 (9.4%) |
| GLM-5.3 | 270 | 231 | 0.539 | 79 / 92 / 99 | 130 | 26.333 (9.8%) |
| Qwen4-Max | 227 | 274 | 0.453 | 73 / 73 / 81 | 173 | 24.333 (10.7%) |

The "minimum" column is `400 - Found`.

### 6.2 Estimated total and claimed coverage (truth: 501)

| Model | `equal_catch` | `chao` | `darroch` | `beta_binomial` |
|---|---:|---:|---:|---:|
| GLM-5.4 | 296.411 (0.962) | 315.682 (0.903) | 400.101 (0.712) | 402.11 (0.709) |
| Hy4 | 285.735 (0.969) | 300.045 (0.923) | 354.411 (0.782) | 347.56 (0.797) |
| GLM-5.3 | 279.755 (0.965) | 292.612 (0.923) | 334.038 (0.808) | 327.93 (0.823) |
| Qwen4-Max | 237.120 (0.957) | 251.333 (0.903) | 307.873 (0.737) | 308.00 (0.737) |

`Rcapture` independently reproduces the first three columns.

### 6.3 95% intervals

| Model | `equal_catch` | `chao` | `darroch` | `beta_binomial` lower end |
|---|---|---|---|---:|
| GLM-5.4 | 288.8–304.1 | 298.9–336.1 | 327.3–576.2 | 322.5 |
| Hy4 | 278.6–292.4 | 287.1–316.0 | 303.9–468.3 | 300.6 |
| GLM-5.3 | 271.9–286.9 | 279.3–310.1 | 292.5–429.4 | 289.8 |
| Qwen4-Max | 229.2–244.8 | 236.3–268.0 | 252.2–452.9 | 248.9 |

Intervals containing 501: none for `equal_catch` or `chao`; GLM-5.4 for `darroch`; GLM-5.4, Hy4 and Qwen4-Max for `beta_binomial`.

### 6.4 Same fit, different totals

| Model | Chao | Poisson2 | Darroch | Gamma3.5 | Shared deviance | Blind share if total is 501 |
|---|---:|---:|---:|---:|---:|---:|
| GLM-5.4 | 315.153 | 343.912 | 400.101 | 511.848 | 0.649 | 0.197 |
| Hy4 | 299.565 | 318.795 | 354.411 | 421.532 | 2.295 | 0.306 |
| GLM-5.3 | 291.670 | 307.252 | 334.038 | 380.865 | 8.010 | 0.345 |
| Qwen4-Max | 251.105 | 271.152 | 307.873 | 376.304 | 1.738 | 0.385 |

These Chao values allow run-specific rates, so they differ slightly from Section 6.2. GLM-5.3 fits less well than the others; note this on the methods page.

### 6.5 Planted-flaw pass marks (80% target, 95% confidence)

| Planted | Must find at least | Chance of passing if truly 85% | 90% | 95% |
|---:|---:|---:|---:|---:|
| 10 | Cannot pass | 0.000 | 0.000 | 0.000 |
| 14 | 14 | 0.103 | 0.229 | 0.488 |
| 20 | 20 | 0.039 | 0.122 | 0.358 |
| 30 | 28 | 0.151 | 0.411 | 0.812 |
| 50 | 45 | 0.219 | 0.616 | 0.962 |
| 100 | 87 | 0.347 | 0.876 | 1.000 |

If planted flaws have four times the odds of being found, true coverage of 0.569 reads as **0.841**. At twice the odds it reads 0.725; at half, 0.398.

### 6.6 Wrong sign-offs, averaged over four models

| Rule | 70% target | 80% target | 90% target |
|---|---:|---:|---:|
| Planted check, 50 flaws | <0.001 | <0.001 | <0.001 |
| `beta_binomial` | 1.00 | 0.25 | 0.00 |
| `darroch` | 1.00 | 0.25 | 0.00 |
| Last run added under 10% | 0.50 | 0.50 | 0.50 |
| `chao` | 1.00 | 1.00 | 1.00 |
| `equal_catch` | 1.00 | 1.00 | 1.00 |

Required ranking at 80%, best first: planted check; `beta_binomial` and `darroch` tied; last-run rule; `chao` and `equal_catch` tied. The 10% cut-off is arbitrary and the observed shares sit close to it, so do not make the last-run rule a headline.

### 6.7 Simulation checkpoints

| Spread | Blind share | Runs | Actual | Claimed, `equal_catch` | Claimed, Chao |
|---:|---:|---:|---:|---:|---:|
| 0 | 0 | 3 | 0.784 | 0.784 | 0.786 |
| 2 | 0 | 3 | 0.626 | 0.933 | 0.863 |
| 2 | 0.20 | 3 | 0.582 | 0.961 | 0.905 |
| 2 | 0 | 10 | 0.818 | 0.999 | 0.914 |
| 2 | 0.20 | 10 | 0.711 | 1.000 | 0.945 |

The first row is the control: when every flaw is equally easy to find, the estimators work. More runs raise actual coverage but do not remove the overstatement.

### 6.8 Tolerances

| Output | Must match |
|---|---|
| Counts and pass marks | Exactly |
| Deterministic values | Three decimals, except `beta_binomial` totals: within 0.05 |
| Interval ends | Within ±5%; the `beta_binomial` upper end is not checked |
| Whether each interval contains 501 | Exactly |
| Simulation | Within ±5% |
| Rule ranking at 80% | Exactly, including ties |

## 7. Figures and board text

| Figure | Page | Design |
|---|---|---|
| 1. What the audit claims and what it found | Index | One row per model. A dot for actual coverage and a dot for `equal_catch` claimed coverage, joined by a line, both labelled |
| 2. How far each method gets | Evidence | Estimated totals with intervals by model and method; vertical line at 501; open-ended arrow where there is no useful upper limit |
| 3. Same fit, different answer | Evidence | The four `Mth` totals per model on one line, with 501 marked |
| 4. What a planted check can prove | Control | Chance of passing against true coverage for 20, 50 and 100 planted flaws |
| 5. When overlap misleads | Methods | Heat map of overstatement by spread and blind share; one panel per number of runs |

Use one accent colour, direct labels and a coverage axis from 0 to 100%. Do not rely on colour alone. Give every figure alt text and a caption that states its finding.

**Index headline:** "Repeat audits implied at least 90% of flaws were found. The real figure was 45–57%."

**Three questions for the board:**

1. How do we know what the audit missed, other than by running it again?
2. When we hid known flaws, how many did it find, and how many did we hide?
3. Who confirmed that the hidden flaws were as hard to find as real ones?

**Wording:** say "found" and "missed" on the index page, with one note that "found" means proven with a working exploit. Keep "capture-recapture", "heterogeneity" and "identifiability" on the methods page. No em dashes or hype.

## 8. Build steps

Finish each check before starting the next step.

| Step | Work | Check |
|---|---|---|
| 0. Setup | Create the structure, `renv`, config and data. Run the prototype into `reference/` | Seven counts reproduce every published run total and union |
| 1. Estimators | `R/estimators.R` and tests | Section 6.2 matches; first three methods agree with `Rcapture` |
| 2. Uncertainty | Intervals and same-fit table | Sections 6.3 and 6.4 match |
| 3. Planted check | `R/planted.R`, pass marks, bias and sign-off rules | Sections 6.5 and 6.6 match |
| 4. Simulation | `R/simulate.R` | Section 6.7 matches; control row overstates by less than 0.01 |
| 5. Pages | Figures, then methods, evidence, control and index, in that order | `quarto render` runs cleanly; word limits met |
| 6. Final review | Complete `QA_NOTES.md` | Every item in Section 10 passes |

`scripts/run_all.R` must rebuild all results from a clean session in under three minutes.

**Tests to include:** published totals; all reference tables; `equal_catch` returns the true total on exact equal-chance data; `chao` returns `NA` when `f2 = 0`; no pass is possible with 10 planted flaws; changing `true_total` changes actual coverage but no estimate. The last test proves the estimators never see the answer.

## 9. Stop points

Stop and report to the owner if:

1. The overlap counts do not reproduce the published totals.
2. A deterministic estimate misses its tolerance after checking the formula against `Rcapture`.
3. The rule ranking differs from Section 6.6.
4. The simulation control row overstates coverage by 0.01 or more.
5. The paper has been revised and its Figure 7 or 12 counts have changed.

## 10. Definition of done

- [ ] All tests pass and the site renders from a clean clone without network access, once packages are installed.
- [ ] Every number in the prose traces to `results/`.
- [ ] The index page answers the question in its first two sentences and stays within 500 words.
- [ ] Each "must not say" item in Section 2 has been checked against the final text.
- [ ] The limits below appear on the methods page, with the first three also on the index page.
- [ ] Figures are readable on a phone and in greyscale.
- [ ] Sources are linked, and VSAT is credited as prior work.
- [ ] `QA_NOTES.md` lists reference values, built values and differences.

### Limits to publish

1. Four models, one benchmark, three runs each, on the same flaws. This is not four independent studies.
2. The 501 flaws were planted. Real flaws may be easier or harder to find.
3. A "missed" flaw may have been noticed but not proven with a working exploit.
4. The codebases also contain real, unplanted flaws, which are outside the 501.
5. Published totals cannot show results by codebase or flaw type.
6. The study does not test whether a stopping rule works on a single codebase.

## 11. Sources

- CyberPlayground paper: <https://arxiv.org/abs/2612.18102>. Figure 7 (GLM-5.4), Figure 12 (other three models), and the pooled 79.8% result.
- Chao (1987), lower-bound estimator: <https://doi.org/10.2307/2531532>
- Link (2003), different totals with the same fit: <https://doi.org/10.1111/j.0006-341X.2003.00129.x>
- Baillargeon and Rivest (2007), `Rcapture`: <https://www.jstatsoft.org/article/view/v019i05>
- Knight and Ammann, error-seeding experiment: <https://ntrs.nasa.gov/api/citations/19860020890/downloads/19860020890.pdf>
- Capture-recapture in software inspections: <https://dl.acm.org/doi/10.1109/32.852741>
- VSAT, prior use on AI web audits: <https://doi.org/10.5281/zenodo.22929082>
