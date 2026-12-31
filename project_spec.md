# Project spec: How Much Did the Audit Miss?

Approved 2026-12-30. The base document is `audit-miss-plan/DEVELOPMENT_PLAN.md`; this file records only what differs.

**Tier:** Medium (5 rendered pages, plus `license.qmd`).

| Page | Sidebar label | Body word limit |
|---|---|---|
| `index.qmd` | Overview | 500 |
| `evidence.qmd` | Evidence | 900 |
| `control.qmd` | Planted check | 800 |
| `methods.qmd` | Methods | none |
| `reproducibility.qmd` | Reproducibility | none |

Word limits cover body text only, not reader notes, captions or tables.

**Headline:** "The two common estimates said at least 90% of flaws were found. The real figure was 45–57%."

**Changes where skills and instructions override the plan**

- Reproducibility page added; session information and the full limitations list live there.
- `params.yaml` and `run_all.R` at the root (not `config/`, `scripts/`).
- Tidyverse style, `renv`; left sidebar, logo, footer, license page; Introduction section and no abstract.
- The four frequentist estimators are kept, although the R guide prefers Bayesian models: they are what the study tests.
- From the 2026-12-31 review: `run_all.R` runs the tests and a failure blocks the render, including on the Reproducibility page (`stop_on_failure = TRUE`, unlike the skill template). Figures have a second, narrow drawing for phones. The publication date stays 2027-01-07.
