
<!-- README.md is generated from README.Rmd. Please edit that file. -->

# safePivot <img src="man/figures/logo.png" align="right" height="138" alt="" />

[![R-CMD-check](https://github.com/dongwenluo/safePivot/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/dongwenluo/safePivot/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/dongwenluo/safePivot/branch/main/graph/badge.svg)](https://app.codecov.io/gh/dongwenluo/safePivot?branch=main)

safePivot is a drag-and-drop pivot table for R, R Markdown and Shiny.
What you see on screen, R can compute again: the same rows, columns,
filters, values and totals, ready for a report or an Excel file.

- **Empty, missing and zero are three things.** Each has its own counts
  and percentages, and a missing value never becomes a zero.
- **R equals the screen.** Tested in a real browser, cell by cell, for
  all aggregators.
- **Factor levels keep their order**, in tables and charts.
- **Heatmaps, charts and marks** for zero, empty, high and low cells.
- **A Shiny module** with download buttons, in one line.

## Installation

``` r
# install.packages("remotes")
remotes::install_github("dongwenluo/safePivot")
```

Writing Excel files also needs the package openxlsx.

## On screen

``` r
library(safePivot)

safePivot(
  mtcars,
  rows = "cyl", cols = "gear", vals = "mpg", aggregator = "Mean",
  renderer = "Heatmap", heatmap_palette = "green"
)
```

<img src="man/figures/README-heatmap.png" alt="Heatmap of mean mpg by cylinders and gears" width="1031">

Drag variables to the rows (left) or the columns (top), and choose the
renderer, the aggregator and the value at the top left. Click the
triangle of a variable to filter it.

## In R

``` r
library(safePivot)

safe_pivot_compute(
  mtcars,
  rows = "cyl", cols = "gear", vals = "mpg", aggregator = "Mean",
  totals = TRUE
)
#> <safe_pivot> Mean of mpg
#> rows:    cyl
#> columns: gear
#> 
#>     cyl        3        4     5   Totals
#>       4 21.50000 26.92500 28.20 26.66364
#>       6 19.75000 19.75000 19.70 19.74286
#>       8 15.05000       NA 15.40 15.10000
#>  Totals 16.10667 24.53333 21.38 20.09062
```

## Empty, missing and zero

``` r
quality <- data.frame(
  row = c("A", "A", "A", "B", "B", "C"),
  col = c("X", "X", "Y", "X", "Y", "X"),
  y   = c(0, 1, NA, 0, 5, NA)
)

safe_pivot_compute(quality, "row", "col", "y", "N missing")$wide
#>   row X  Y
#> 1   A 0  1
#> 2   B 0  0
#> 3   C 1 NA
```

`A x Y` and `C x X` have a missing value; `C x Y` has no record at all.
On screen zeros are yellow, high values orange, low values blue, and
cells with nothing to show are hatched:

<img src="man/figures/README-conditional-format.png" alt="Conditional formatting: zero cell in yellow, highest value in orange, empty cells hatched" width="666">

## In Shiny

``` r
library(shiny)

shinyApp(
  fluidPage(safePivotExportUI("cars")),
  function(input, output) {
    safePivotExportServer("cars", mtcars, rows = "cyl", cols = "gear", vals = "mpg",
                          aggregator = "Mean", renderer = "Heatmap")
  }
)
```

The CSV and Excel files hold the table as the user left it, in Excel
with its colours and number formats.

## More

- [Getting
  started](https://dongwenluo.github.io/safePivot/articles/safePivot.html)
- [Using safePivot in
  Shiny](https://dongwenluo.github.io/safePivot/articles/using-safePivot-in-shiny.html)
- [R and the browser give the same
  result](https://dongwenluo.github.io/safePivot/articles/same-result.html)
- `` ?`safePivot-aggregators` `` lists the aggregators

## Acknowledgements

safePivot is built on [PivotTable.js](https://pivottable.js.org) by
Nicolas Kruchten and on [plotly.js](https://plotly.com/javascript/), and
was inspired by the R package rpivotTable. See `inst/COPYRIGHTS` for the
bundled libraries.
