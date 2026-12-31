# Shiny bindings for safePivot

The state of the table on screen is available as
`input$<outputId>_config`, for
[`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md).

## Usage

``` r
safePivotOutput(outputId, width = "100%", height = "600px")

renderSafePivot(expr, env = parent.frame(), quoted = FALSE)
```

## Arguments

- outputId:

  Output variable name.

- width, height:

  Width and height of the widget, as CSS sizes such as `"100%"`,
  `"400px"` or `"80vh"`.

- expr:

  An expression that returns a
  [`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md)
  widget.

- env:

  Environment in which to evaluate `expr`.

- quoted:

  Whether `expr` is already quoted.

## Value

`safePivotOutput()` gives a Shiny output element, `renderSafePivot()` a
render function.

## See also

[`safePivotExportServer()`](https://dongwenluo.github.io/safePivot/reference/safePivotExportUI.md)
for a table with download buttons.

## Examples

``` r
if (FALSE) { # interactive()
library(shiny)
shinyApp(
  fluidPage(safePivotOutput("pivot"), verbatimTextOutput("state")),
  function(input, output) {
    output$pivot <- renderSafePivot(safePivot(mtcars, "cyl", "gear", "mpg", "Mean"))
    output$state <- renderPrint(str(input$pivot_config))
  }
)
}
```
