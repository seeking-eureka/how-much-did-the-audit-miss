# How Much Did the Audit Miss?

> A security team runs the same AI code audit three times and uses the overlap between runs to estimate how many flaws are left. Is "very few" a safe conclusion?

**Author:** Patrick Lefler

**Published:** 2027-01-07

**Rendered:** https://seeking-eureka.com/how-much-did-the-audit-miss/

---

## Introduction

Repeat audits that keep turning up many of the same flaws can look nearly complete. This study tests that reading against a known total. The [CyberPlayground benchmark](https://arxiv.org/abs/2612.18102) planted 501 flaws in real codebases and published how the findings of three repeat audits overlap for four AI models. Standard "how many are left?" estimators are applied to those overlaps and compared with the truth.

This study uses published counts from one benchmark. It makes no AI model runs and contains no cost or loss data. It does not show how often AI audits miss flaws in general, and it is not security advice.

---

## Overview

Four capture-recapture estimators are fitted to seven overlap counts per model: equal catchability, the Chao lower bound, a log-linear model and a beta-binomial model. Bootstrap intervals, a set of models that fit equally well but give different totals, and a simulation show why overlap alone cannot settle the answer. A planted-flaw check (hide known flaws, run the audit, count what it finds) is then compared with the estimators as a sign-off rule.

"Found" means the model proved the flaw with a working exploit, as scored by the benchmark.

---

## Key Findings

Figures are from the 2026-12-31 build.

- **The two common estimates were far too high.** Equal-chance and Chao estimates implied 90% to 97% coverage after three runs. Actual coverage was 45% to 57%.

- **Allowing some flaws to be harder to find gets closer, but not close enough.** Those two methods implied 71% to 82%, and their answers depend on an assumption the counts cannot check.

- **Missed flaws were findable.** For every model, other models proved at least 115 to 173 flaws that its own three runs missed.

- **The same counts support very different totals.** Four published variants fit each model equally well. One gives 512 for GLM-5.4, above the true 501, but a team without the known total could not tell which to believe.

- **A planted-flaw check measures coverage directly, with a cost.** It almost never approved these audits, though the two harder-flaw estimates also approved none when held to the same margin for luck. Its advantage is with blind spots: in a simulation where 25% of flaws cannot be found, the beta spread rule approved a weak audit 86% of the time and the planted check 0.1%. The cost: with 50 planted flaws and an 80% target, an audit that truly finds 85% passes only 22% of the time.

The planted-flaw result holds only if planted flaws are as hard to find as real ones. In the study its results rest partly on construction, because its flaws are a random draw from the ones being estimated.

---

## Limitations

1. Four models, one benchmark, three runs each, on the same flaws. These are not four independent studies.
2. The 501 flaws were planted. Real flaws may be easier or harder to find.
3. A "missed" flaw may have been noticed but not proven with a working exploit.
4. The codebases also contain real, unplanted flaws, which are outside the 501.
5. Published totals cannot show results by codebase or flaw type.
6. The study does not test whether a stopping rule works on a single codebase.

This is not the first use of capture-recapture on AI audits. [VSAT](https://doi.org/10.5281/zenodo.22929082) already applies it, with a stopping rule, to AI web application audits.

---

## Reproduce

```bash
git clone https://github.com/seeking-eureka/how-much-did-the-audit-miss.git
cd how-much-did-the-audit-miss
Rscript -e "renv::restore()"
Rscript run_all.R          # writes results/, runs the tests, then renders docs/
```

A failed test stops `run_all.R` before it renders. It needs a UTF-8 locale (for example `LANG=C.UTF-8`). `Rscript run_all.R --results` rebuilds and tests the results without rendering. Pages only read `results/`, so run it after any change to `R/`, `data/` or `params.yaml`.

Tests:

```bash
Rscript -e 'testthat::test_dir("tests/testthat")'
```

---

## Tech Stack

- **Language:** R
- **Framework:** [Quarto](https://quarto.org/) website; packages pinned with `renv`
- **Primary Libraries:** tidyverse (dplyr, tidyr, purrr, readr, ggplot2), gt, Rcapture, testthat
- **Output:** Five-page Quarto website in `docs/` (Overview, Evidence, Planted check, Methods, Reproducibility)

---

## Repository Structure

```
.
├── index.qmd, evidence.qmd, control.qmd, methods.qmd   # Site pages
├── reproducibility.qmd, license.qmd
├── params.yaml            # Every setting, marked as published or assumed
├── data/                  # Counts typed from the paper (Figures 7 and 12, Table 3)
├── run_all.R              # Rebuilds results and site
├── R/                     # Estimators, planted check, simulations, figures
├── results/               # Saved outputs (CSV)
├── reference/             # Reference prototype values, used by the tests
├── tests/testthat/        # Unit and reference tests
├── docs/                  # Rendered site
├── assets/, theme.scss, _quarto.yml, references.bib
├── renv/, renv.lock       # Pinned packages
├── project_spec.md, QA_NOTES.md
├── audit-miss-plan/       # Original development plan, prototype script and its reference output
└── LICENSE
```

---

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE). The source paper and third-party packages keep their own terms (see the Reproducibility page).

---

## Contact

Patrick Lefler · [LinkedIn](https://www.linkedin.com/in/patricklefler/) · [patrick-lefler.github.io](https://patrick-lefler.github.io) · [Substack](https://substack.com/@pflefler)
