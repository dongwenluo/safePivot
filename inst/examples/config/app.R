# Without the module: read the state of the widget and compute in R.
#   shiny::runApp(system.file("examples", "config", package = "safePivot"))

library(shiny)
library(safePivot)

ui <- fluidPage(
  titlePanel("The table on screen, computed again in R"),
  safePivotOutput("pivot", height = "450px"),
  tableOutput("in_r"),
  verbatimTextOutput("state")
)

server <- function(input, output, session) {
  output$pivot <- renderSafePivot({
    safePivot(iris, rows = "Species", vals = "Sepal.Length", aggregator = "Median")
  })

  result <- reactive({
    # The defaults are used until the widget has reported its state.
    safe_pivot_compute_from_config(
      iris, input$pivot_config,
      default_rows = "Species", default_vals = "Sepal.Length",
      default_aggregator = "Median", totals = TRUE
    )
  })

  output$in_r <- renderTable(result()$wide, digits = 3)
  output$state <- renderPrint(result())
}

shinyApp(ui, server)
