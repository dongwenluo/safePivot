# Handover: 0.3.0 (branch `claude/awesome-cray-4ehpsl`)

Goal: ready for CRAN. The rules of the code are in `CLAUDE.md`, all changes in `NEWS.md`.

## Where things are

| Part | File |
|---|---|
| missing, number, order | `R/values.R` |
| groups and statistics | `R/engine.R`; aggregators in `R/aggregators.R` |
| result, totals, sort order | `R/compute-pivot.R`; filters in `R/filters.R` |
| Excel and other files | `R/export.R` |
| Shiny | `R/shiny.R` |
| browser | `inst/htmlwidgets/safePivot.js` and `lib/safePivot/*.js` |
| R equals browser | `tests/testthat/test-browser-*.R`, `helper-browser.R` |

## Decisions

- Aggregation stays in PivotTable.js; R sends classified values and the group order.
- Only a relative rule (1e-12) for sums that cancel; no absolute tolerance.
- `docs/` is not in git: the workflow builds the site into the branch `gh-pages`.
- Plotly's "upload to cloud" button is off.

## Left to the maintainer

- The pull request and the merge.
- Before CRAN: `devtools::check_win_devel()`, then `devtools::submit_cran()`.

## Ideas, not done

- `List unique values` sorted by value may have another order in R.
- The widget shows one value variable at a time.
