# QA notes

Built 2026-12-30 with R 4.5.2. Reference values are the CSVs supplied with the development plan (`reference/`).

## Source checks

- arXiv:2612.18102 is at version 1 (2026-12-11). All 28 overlap counts, the run totals and unions match Figures 7 and 12 by eye.
- The pooled 79.8% and the 178 tasks, 90 projects and 501 flaws match the paper.
- Metadata for Chao, Link, Baillargeon and Rivest, Briand et al., Knight and Ammann, and VSAT was retrieved from DOI or NASA records.
- Rerunning the supplied prototype reproduces the supplied CSVs, except bootstrap interval ends (mean relative difference 0.07% low, 3% high).

## Point estimates (estimated total flaws)

|model     |estimator     |reference |built   |difference |
|:---------|:-------------|:---------|:-------|:----------|
|GLM-5.4   |equal_catch   |296.411   |296.411 |-0.000     |
|GLM-5.4   |chao          |315.682   |315.682 |0.000      |
|GLM-5.4   |darroch       |400.101   |400.101 |-0.000     |
|GLM-5.4   |beta_binomial |402.114   |402.114 |0.000      |
|Hy4       |equal_catch   |285.735   |285.735 |0.000      |
|Hy4       |chao          |300.045   |300.045 |-0.000     |
|Hy4       |darroch       |354.411   |354.411 |0.000      |
|Hy4       |beta_binomial |347.559   |347.559 |-0.000     |
|GLM-5.3   |equal_catch   |279.755   |279.755 |0.000      |
|GLM-5.3   |chao          |292.612   |292.612 |-0.000     |
|GLM-5.3   |darroch       |334.038   |334.038 |0.000      |
|GLM-5.3   |beta_binomial |327.926   |327.926 |-0.000     |
|Qwen4-Max |equal_catch   |237.120   |237.120 |-0.000     |
|Qwen4-Max |chao          |251.333   |251.333 |0.000      |
|Qwen4-Max |darroch       |307.873   |307.873 |-0.000     |
|Qwen4-Max |beta_binomial |308.000   |308.000 |0.000      |

## 95% intervals

Built with 20,000 bootstrap draws; the reference used 2,000.

|model     |estimator     |reference |built |low diff |high diff |covers 501 (ref/built) |
|:---------|:-------------|:---------|:-----|:--------|:---------|:----------------------|
|GLM-5.4   |equal_catch   |288.8 to 304.0 |288.3 to 304.3 |-0.2% |+0.1% |FALSE / FALSE |
|GLM-5.4   |chao          |298.9 to 336.1 |299.3 to 336.5 |+0.1% |+0.1% |FALSE / FALSE |
|GLM-5.4   |darroch       |327.3 to 576.2 |327.6 to 568.9 |+0.1% |-1.3% |TRUE / TRUE |
|GLM-5.4   |beta_binomial |322.5 to 1519.9 |322.9 to 1414.3 |+0.1% |-6.9% |TRUE / TRUE |
|Hy4       |equal_catch   |278.6 to 292.4 |278.6 to 292.4 |-0.0% |-0.0% |FALSE / FALSE |
|Hy4       |chao          |287.1 to 316.0 |286.5 to 316.3 |-0.2% |+0.1% |FALSE / FALSE |
|Hy4       |darroch       |303.9 to 468.3 |303.2 to 474.0 |-0.2% |+1.2% |FALSE / FALSE |
|Hy4       |beta_binomial |300.6 to 633.2 |299.8 to 581.6 |-0.3% |-8.1% |TRUE / TRUE |
|GLM-5.3   |equal_catch   |271.9 to 286.9 |272.2 to 287.0 |+0.1% |+0.0% |FALSE / FALSE |
|GLM-5.3   |chao          |279.3 to 310.1 |279.1 to 308.8 |-0.1% |-0.4% |FALSE / FALSE |
|GLM-5.3   |darroch       |292.5 to 429.4 |291.3 to 432.8 |-0.4% |+0.8% |FALSE / FALSE |
|GLM-5.3   |beta_binomial |289.8 to 467.0 |288.6 to 468.7 |-0.4% |+0.4% |FALSE / FALSE |
|Qwen4-Max |equal_catch   |229.2 to 244.8 |229.4 to 244.8 |+0.1% |+0.0% |FALSE / FALSE |
|Qwen4-Max |chao          |236.2 to 268.0 |236.7 to 269.6 |+0.2% |+0.6% |FALSE / FALSE |
|Qwen4-Max |darroch       |252.2 to 452.9 |252.9 to 444.8 |+0.3% |-1.8% |FALSE / FALSE |
|Qwen4-Max |beta_binomial |248.9 to 1273.4 |250.0 to 987.1 |+0.5% |-22.5% |TRUE / TRUE |

## Planted-flaw pass marks, 80% target

| planted| reference| built|
|-------:|---------:|-----:|
|      10|        NA|    NA|
|      14|        14|    14|
|      20|        20|    20|
|      30|        28|    28|
|      50|        45|    45|
|     100|        87|    87|

## Wrong sign-offs, 80% target

This table is the point-estimate rule (`p_sign_off_point`). The site now shows the one-sided lower-bound rule, under which the two harder-flaw estimates approve none.

|rule                | reference| built|
|:-------------------|---------:|-----:|
|equal_catch         |      1.00|  1.00|
|chao                |      1.00|  1.00|
|darroch             |      0.25|  0.25|
|beta_binomial       |      0.25|  0.25|
|planted_50          |      0.00|  0.00|
|few_new_in_last_run |      0.50|  0.50|

The ranking, ties included, matches.

## Simulation

Largest relative difference across all 36 settings and three columns: 8.9e-14%.

## Stop points

None triggered: totals reproduce, estimates are within tolerance, ranking matches, control row overstates by less than 0.01, paper not revised.

## Definition of done

- Tests: 23 tests, no failures. `run_all.R` stops before rendering if one fails: checked by changing GLM-5.4 `missed` to 999 in a scratch copy of `reference/basic.csv` (exit 1, `docs/` unchanged).
- A C locale stops `run_all.R` with the UTF-8 message.
- Fresh restore: on 2026-12-31, `renv::restore()` into an empty library and cache downloaded all 93 packages on macOS with R 4.5.2 and Quarto 1.11.10, and `run_all.R` then wrote identical `results/`. The reviewer reports that a clean restore also worked on Linux with R 4.5.2 and Quarto 1.11.10 (not rechecked here).
- Body words (excluding reader notes, captions, tables): index 377 of 500, evidence 286 of 900, control 300 of 800. Longest reader note: under 85 words.
- Numbers in the prose come from `results/` or `params.yaml` or `data/` through inline R. Exceptions: fixed words such as "three runs", and figure and table numbers in citations.
- Protected values unchanged.
- Viewed in headless Chrome at 1280 and 390 px. No page scrolls sideways. At 390 px, two wide tables scroll inside their own block: Evidence Table 1 (44 px) and the Methods variants table (82 px).
- Figures: desktop shows them at 560 px (plot text about 14 px). Below 768 px a separate narrow drawing is shown (plot text about 13 px). Not tested on a physical phone or with a greyscale print.
- Stress test for grouping: highest upper limit 363 at a design effect of 4.

## Review fix list, 2026-12-31

- M1 to M6, S1 to S10, S12, N1, N2, N4 and N5 applied. S11: date kept at the owner's decision. N3: `audit-miss-plan/` kept and listed in the README, at the owner's decision.
- M5 departs from the reproducibility skill template, which uses `stop_on_failure = FALSE` on the page; the owner chose `TRUE` for this project.
- S1: simulated approval at 90% coverage for the planted check is 0.605, against 0.62 expected within 0.01. A 100,000-repetition check gives 0.616; with 400 repetitions the standard error is about 0.006, so the gap is simulation noise. The seed was not changed. All other values are within tolerance.
- N5: 20,000 draws changed no `covers_truth`, `no_upper_limit` or sign-off value. Beta-spread upper limits moved considerably (Qwen4-Max 1,430 to about 990), so the old values were noisy.
- Small wording trims beyond the list, to keep reader notes under 85 words: the Overview plot note and two notes on the Planted check page.
- "Wins by construction" wording on the Planted check and Methods pages and in the README was softened, since two estimates now tie on the four audits.

## Differences from the plan

See `project_spec.md`. Also: the "no useful upper limit" label is applied by rule (upper end above 3 times the estimate), which selects GLM-5.4 and Qwen4-Max as the plan requires.
The plan says a seed change moved the beta-binomial upper end by up to 27%; that was not re-measured, so the site does not quote it.
