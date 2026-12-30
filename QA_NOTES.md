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

|model     |estimator     |reference       |built           |low diff |high diff |covers 501 (ref/built) |
|:---------|:-------------|:---------------|:---------------|:--------|:---------|:----------------------|
|GLM-5.4   |equal_catch   |288.8 to 304.0  |288.7 to 304.2  |-0.0%    |+0.0%     |FALSE / FALSE          |
|GLM-5.4   |chao          |298.9 to 336.1  |298.9 to 336.0  |+0.0%    |-0.0%     |FALSE / FALSE          |
|GLM-5.4   |darroch       |327.3 to 576.2  |327.3 to 577.8  |-0.0%    |+0.3%     |TRUE / TRUE            |
|GLM-5.4   |beta_binomial |322.5 to 1519.9 |322.5 to 1515.4 |+0.0%    |-0.3%     |TRUE / TRUE            |
|Hy4       |equal_catch   |278.6 to 292.4  |278.7 to 292.4  |+0.0%    |-0.0%     |FALSE / FALSE          |
|Hy4       |chao          |287.1 to 316.0  |287.1 to 316.0  |+0.0%    |+0.0%     |FALSE / FALSE          |
|Hy4       |darroch       |303.9 to 468.3  |304.0 to 467.4  |+0.0%    |-0.2%     |FALSE / FALSE          |
|Hy4       |beta_binomial |300.6 to 633.2  |300.6 to 633.2  |-0.0%    |+0.0%     |TRUE / TRUE            |
|GLM-5.3   |equal_catch   |271.9 to 286.9  |271.8 to 286.9  |-0.0%    |+0.0%     |FALSE / FALSE          |
|GLM-5.3   |chao          |279.3 to 310.1  |279.3 to 310.1  |-0.0%    |+0.0%     |FALSE / FALSE          |
|GLM-5.3   |darroch       |292.5 to 429.4  |291.9 to 429.4  |-0.2%    |-0.0%     |FALSE / FALSE          |
|GLM-5.3   |beta_binomial |289.8 to 467.0  |289.6 to 467.0  |-0.1%    |-0.0%     |FALSE / FALSE          |
|Qwen4-Max |equal_catch   |229.2 to 244.8  |229.2 to 244.8  |+0.0%    |+0.0%     |FALSE / FALSE          |
|Qwen4-Max |chao          |236.2 to 268.0  |236.1 to 268.5  |-0.1%    |+0.2%     |FALSE / FALSE          |
|Qwen4-Max |darroch       |252.2 to 452.9  |252.3 to 456.1  |+0.1%    |+0.7%     |FALSE / FALSE          |
|Qwen4-Max |beta_binomial |248.9 to 1273.4 |249.8 to 1429.6 |+0.4%    |+12.3%    |TRUE / TRUE            |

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

- Tests: 14 tests, no failures. Clean copy rebuilt with HTTP proxies blocked, using the already installed `renv` library (a fresh `renv::restore()` was not tested).
- Body words (excluding reader notes, captions, tables): index 344 of 500, evidence about 150 of 900, control about 145 of 800.
- Numbers in the prose come from `results/` or `params.yaml` through inline R. Exceptions: fixed words such as "three runs", and figure numbers in citations of the paper.
- Index: answer in the first two sentences.
- "Must not say" items, read against the final text: no general miss-half claim; the 512 variant is stated; no correction factor; VSAT credited and no first-study claim; Chao described as a lower bound.
- Limits: all six on the reproducibility page, first three on the index page.
- Figures: shown at 560 px on desktop, so plot text is about 14 px, matching the tables. At 390 px width they shrink to fit and text is small (about 7 to 8 px); tapping opens a larger view. The plan's phone readability item is only partly met. Shapes, line styles and labels carry meaning without colour. Not tested on a physical phone or with a greyscale print.

## Differences from the plan

See `project_spec.md`. Also: the "no useful upper limit" label is applied by rule (upper end above 3 times the estimate), which selects GLM-5.4 and Qwen4-Max as the plan requires.
The plan says a seed change moved the beta-binomial upper end by up to 27%; that was not re-measured, so the site does not quote it.
