# A pivot table with download buttons, in a few lines:
#   shiny::runApp(system.file("examples", "export", package = "safePivot"))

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
