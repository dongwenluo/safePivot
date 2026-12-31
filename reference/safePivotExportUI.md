# A pivot table with download buttons, as a Shiny module

Shows a
[`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md)
widget with download buttons. What is downloaded is the table on screen,
computed again in R: rows, columns, values, filters, totals and, in
Excel, the colours. Before the user has touched the table the arguments
of the widget are used, so the download is right from the start.

## Usage

``` r
safePivotExportUI(id, height = "600px", formats = c("csv", "xlsx"))

safePivotExportServer(id, data, ..., totals = NULL, file_name = "safePivot")
```

## Arguments

- id:

  Module id; the same for both functions.

- height:

  Height of the widget.

- formats:

  Download buttons to show: any of `"csv"`, `"xlsx"` (needs the package
  openxlsx), `"rds"` and `"rdata"`.

- data:

  A data frame, or a reactive that returns one.

- ...:

  Named arguments of
  [`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md),
  such as `rows`, `vals` or `heatmap_palette`. Each may be a reactive.

- totals:

  Totals in the result; see
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md).
  `NULL` (the default) follows `show_row_totals` and `show_col_totals`
  of the widget.

- file_name:

  Name of the files, without extension. May be a reactive.

## Value

`safePivotExportUI()` gives the user interface.
`safePivotExportServer()` returns a reactive with the result of
[`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md)
for the table on screen.

## Examples

``` r
if (FALSE) { # interactive()
library(shiny)
shinyApp(
  fluidPage(safePivotExportUI("cars"), tableOutput("same_in_r")),
  function(input, output) {
    pivot <- safePivotExportServer(
      "cars", mtcars,
      rows = "cyl", cols = "gear", vals = "mpg", aggregator = "Mean"
    )
    output$same_in_r <- renderTable(pivot()$wide)
  }
)
}
```
