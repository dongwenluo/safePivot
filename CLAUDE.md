# safePivot: notes for maintainers and coding agents

safePivot is an R htmlwidget around PivotTable.js. Its promise: **the R result
(`safe_pivot_compute()`) equals the table on screen.** Every rule below protects that.

## Rules (one decision, one place)

- One definition of missing, numeric, zero and key: `R/values.R`. The browser gets
  values already classified by R; it never decides for itself.
- `NA`, `NaN`, blank text, the aliases (`NA`, `NaN`, `null`, `undefined`, `-`) and text equal
  to `missing_label` are missing. `Inf` is a value but not a number. Factors count by
  their labels. Dates are not numbers.
- Missing is not zero: a percentage or fraction of a cell without numbers is empty.
- No absolute tolerance. Zero means exactly 0. (A mean or sum that cancels to
  rounding error, relative to its own terms, has no percentage.)
- Groups are integer ids, never pasted text. Order: factor levels, numbers, then
  natural text order, then `NA`. R sends the order to the browser.
- Aggregators are rows of the table in `R/aggregators.R`; both sides read it.
- Every change of a number in a result is listed in `NEWS.md`.

## Checks

```sh
Rscript -e 'devtools::document()'
Rscript -e 'devtools::test()'                       # includes the browser parity tests
SAFEPIVOT_REQUIRE_BROWSER=true Rscript -e 'devtools::test(filter = "browser")'
R CMD build . && R CMD check --as-cran safePivot_*.tar.gz
```

- The parity tests need `chromote` and Chrome or Chromium (`CHROMOTE_CHROME` sets the path).
- `tests/testthat/fixtures/` holds results of 0.2.0; never regenerate them with new code.
- Screenshots in the docs: see the header of `tools/doc-figures/figures.R`.
