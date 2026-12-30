# How Much Did the Audit Miss?

A four-model, one-benchmark study of whether overlap between repeat AI code audits shows how much was found. It does not: on these published counts, the two common estimates claimed at least 90% coverage against an actual 45-57%.

An R and Quarto website. Inputs: `data/overlaps.csv` and `params.yaml`.

```bash
Rscript -e 'renv::restore()'
Rscript run_all.R          # results/*.csv, then docs/
Rscript -e "testthat::test_dir('tests/testthat')"
```

`reference/` holds the output of the reference prototype, used only by the tests. Code is MIT licensed; see [LICENSE](LICENSE).
