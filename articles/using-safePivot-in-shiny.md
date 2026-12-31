# Using safePivot in Shiny

The browser shows the table; R computes it again for download. Nothing
is read from the HTML: the widget reports its *settings*, and R applies
them to the original data.

## A table with download buttons

The module does it all:

``` r

library(shiny)
library(safePivot)

ui <- fluidPage(
  titlePanel("Fuel use of cars"),
  safePivotExportUI("cars", formats = c("csv", "xlsx", "rds"))
)

server <- function(input, output, session) {
  safePivotExportServer(
    "cars", mtcars,
    rows = "cyl", cols = "gear", vals = "mpg", aggregator = "Mean",
    renderer = "Heatmap", heatmap_palette = "green", file_name = "cars"
  )
}

shinyApp(ui, server)
```

![Shiny app: pivot table as a heatmap with CSV, Excel and RDS download
buttons above](figures/shiny-export-app.png)

Shiny app: pivot table as a heatmap with CSV, Excel and RDS download
buttons above

The files hold the table on screen: rows, columns, value, filters, sort
order and totals. The Excel file has its colours and number formats too.
Before the user has changed anything, the arguments of the widget are
used.

[`safePivotExportServer()`](https://dongwenluo.github.io/safePivot/reference/safePivotExportUI.md)
takes all arguments of
[`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md);
each may be a reactive, and so may the data. It returns the result as a
reactive:

``` r

server <- function(input, output, session) {
  pivot <- safePivotExportServer(
    "cars", reactive(subset(mtcars, hp >= input$min_hp)),
    rows = "cyl", vals = "mpg", aggregator = reactive(input$aggregator)
  )
  output$summary <- renderTable(pivot()$wide)
}
```

New data, or a new value of a reactive argument, start the table afresh
from its arguments.

## Doing it yourself

An output with the id `pivot` reports its state as `input$pivot_config`:

``` r

ui <- fluidPage(
  safePivotOutput("pivot", height = "650px"),
  downloadButton("csv", "Download CSV")
)

server <- function(input, output, session) {
  output$pivot <- renderSafePivot({
    safePivot(iris, rows = "Species", vals = "Sepal.Length", aggregator = "Median")
  })

  result <- reactive({
    safe_pivot_compute_from_config(
      iris, input$pivot_config,
      default_rows = "Species",
      default_vals = "Sepal.Length",
      default_aggregator = "Median"
    )
  })

  output$csv <- downloadHandler(
    filename = "pivot.csv",
    content = function(file) safe_pivot_write_csv(result(), file)
  )
}
```

`input$pivot_config` is `NULL` until the widget has drawn. Only then are
the `default_*` arguments used; give them the values you gave
[`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md).
Later, a field the user has cleared stays empty.

The state is a plain list, so this works without a browser too:

``` r

config <- list(
  rows = list("Species"),
  vals = list("Sepal.Length"),
  aggregatorName = "Mean",
  rendererName = "Heatmap",
  exclusions = list(Species = list("setosa"))
)

safe_pivot_compute_from_config(iris, config)
#> <safe_pivot> Mean of Sepal.Length
#> rows:    Species
#> without: Species = setosa
#> 
#>     Species .value
#>  versicolor  5.936
#>   virginica  6.588
```

### Starting filters

Give `safePivot(exclusions = )` and `default_exclusions` the same list.
Values may be written as in R. Missing values are `missing_label` for
text, factors and dates, and `"null"` for numbers and logical values.

``` r

safe_pivot_compute_from_config(
  mtcars, NULL,
  default_rows = "cyl", default_vals = "mpg", default_aggregator = "Mean",
  default_exclusions = list(cyl = c(4, 6))
)$wide
#>   cyl .value
#> 1   8   15.1
```

## Excel files that look like the screen

[`safe_pivot_write_xlsx()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_write_xlsx.md)
follows the renderer in the state: a heatmap for the heatmap renderers,
scaled over the table, the rows or the columns, and marks for zeros,
empty, high and low cells for the others. Palette and thresholds are not
part of the state; the module passes them on, otherwise give them
yourself.

``` r

res <- safe_pivot_compute_from_config(iris, config, totals = TRUE)
safe_pivot_write_xlsx(res, tempfile(fileext = ".xlsx"), heatmap_palette = "green")
```

## Large data

All records are sent to the browser, at most `max_rows` (100,000).
Filter, select or summarise first where you can. R itself is not the
limit: 100,000 records in as many cells take less than a second.
