# ============================================================
# shiny.R
# Shiny bindings and the export module.
# ============================================================

#' Shiny bindings for safePivot
#'
#' The state of the table on screen is available as
#' `input$<outputId>_config`, for [safe_pivot_compute_from_config()].
#'
#' @param outputId Output variable name.
#' @param width,height Width and height of the widget, as CSS sizes such as
#'   `"100%"`, `"400px"` or `"80vh"`.
#' @param expr An expression that returns a [safePivot()] widget.
#' @param env Environment in which to evaluate `expr`.
#' @param quoted Whether `expr` is already quoted.
#'
#' @return `safePivotOutput()` gives a Shiny output element,
#'   `renderSafePivot()` a render function.
#'
#' @seealso [safePivotExportServer()] for a table with download buttons.
#'
#' @examplesIf interactive()
#' library(shiny)
#' shinyApp(
#'   fluidPage(safePivotOutput("pivot"), verbatimTextOutput("state")),
#'   function(input, output) {
#'     output$pivot <- renderSafePivot(safePivot(mtcars, "cyl", "gear", "mpg", "Mean"))
#'     output$state <- renderPrint(str(input$pivot_config))
#'   }
#' )
#'
#' @export
safePivotOutput <- function(outputId, width = "100%", height = "600px") {
  htmlwidgets::shinyWidgetOutput(
    outputId = outputId,
    name = "safePivot",
    width = width,
    height = height,
    package = "safePivot"
  )
}

#' @rdname safePivotOutput
#' @export
renderSafePivot <- function(expr, env = parent.frame(), quoted = FALSE) {
  if (!quoted) {
    expr <- substitute(expr)
  }
  htmlwidgets::shinyRenderWidget(
    expr = expr,
    outputFunction = safePivotOutput,
    env = env,
    quoted = TRUE
  )
}

safe_pivot_export_formats <- c(
  csv = "CSV", xlsx = "Excel", rds = "RDS", rdata = "RData"
)

#' A pivot table with download buttons, as a Shiny module
#'
#' Shows a [safePivot()] widget with download buttons. What is downloaded is
#' the table on screen, computed again in R: rows, columns, values, filters,
#' totals and, in Excel, the colours. Before the user has touched the table the
#' arguments of the widget are used, so the download is right from the start.
#'
#' @param id Module id; the same for both functions.
#' @param height Height of the widget.
#' @param formats Download buttons to show: any of `"csv"`, `"xlsx"` (needs
#'   the package openxlsx), `"rds"` and `"rdata"`.
#' @param data A data frame, or a reactive that returns one.
#' @param ... Named arguments of [safePivot()], such as `rows`, `vals` or
#'   `heatmap_palette`. Each may be a reactive.
#' @param totals Totals in the result; see [safe_pivot_compute()]. `NULL`
#'   (the default) follows `show_row_totals` and `show_col_totals` of the widget.
#' @param file_name Name of the files, without extension. May be a reactive.
#'
#' @return `safePivotExportUI()` gives the user interface.
#'   `safePivotExportServer()` returns a reactive with the result of
#'   [safe_pivot_compute_from_config()] for the table on screen.
#'
#' @examplesIf interactive()
#' library(shiny)
#' shinyApp(
#'   fluidPage(safePivotExportUI("cars"), tableOutput("same_in_r")),
#'   function(input, output) {
#'     pivot <- safePivotExportServer(
#'       "cars", mtcars,
#'       rows = "cyl", cols = "gear", vals = "mpg", aggregator = "Mean"
#'     )
#'     output$same_in_r <- renderTable(pivot()$wide)
#'   }
#' )
#'
#' @export
safePivotExportUI <- function(id, height = "600px", formats = c("csv", "xlsx")) {
  safe_pivot_need_shiny()
  formats <- vapply(formats, safe_pivot_check_choice, "", names(safe_pivot_export_formats), "format")
  if ("xlsx" %in% formats && !requireNamespace("openxlsx", quietly = TRUE)) {
    stop("The Excel download needs the package 'openxlsx'.", call. = FALSE)
  }
  ns <- shiny::NS(id)

  htmltools::tagList(
    # Above the table: its height is fixed, so below there would be a gap.
    htmltools::div(
      class = "safePivot-downloads",
      style = "display: flex; flex-wrap: wrap; gap: 0.5rem; margin-bottom: 0.75rem;",
      lapply(formats, function(f) {
        shiny::downloadButton(ns(f), paste("Download", safe_pivot_export_formats[[f]]))
      })
    ),
    safePivotOutput(ns("pivot"), height = height)
  )
}

#' @rdname safePivotExportUI
#' @export
safePivotExportServer <- function(id, data, ..., totals = NULL, file_name = "safePivot") {
  safe_pivot_need_shiny()
  args <- list(...)
  known <- setdiff(names(formals(safePivot)), "data")
  if (length(args) && (is.null(names(args)) || !all(names(args) %in% known))) {
    stop("Arguments in `...` must be named arguments of safePivot().", call. = FALSE)
  }
  now <- function(x) if (shiny::is.reactive(x)) x() else x

  shiny::moduleServer(id, function(input, output, session) {
    the_data <- shiny::reactive(now(data))
    # The widget's arguments, with the defaults of safePivot().
    settings <- shiny::reactive({
      given <- lapply(args, now)
      out <- lapply(formals(safePivot)[known], eval, envir = baseenv())
      out[names(given)] <- given
      out$unused_layout <- out$unused_layout[[1]]
      out
    })

    output$pivot <- renderSafePivot(do.call(safePivot, c(list(the_data()), settings())))

    # What the user made of it. A new table starts from its arguments again.
    on_screen <- shiny::reactiveVal(NULL)
    # An error in the data belongs in the outputs; in an observer it would end
    # the session.
    shiny::observeEvent(
      try(list(the_data(), settings()), silent = TRUE),
      on_screen(NULL),
      priority = 1
    )
    shiny::observeEvent(input$pivot_config, on_screen(input$pivot_config))

    result <- shiny::reactive({
      s <- settings()
      config <- on_screen() %||% list(
        rows = s$rows, cols = s$cols,
        vals = utils::head(s$vals, 1), # the widget shows one, and says so
        aggregatorName = s$aggregator, rendererName = s$renderer,
        inclusions = s$inclusions, exclusions = s$exclusions
      )
      spec <- safe_pivot_aggregator_spec(unlist(config$aggregatorName))
      shiny::validate(shiny::need(
        !isTRUE(spec$needs_value) || length(unlist(config$vals)) > 0,
        "Choose a value variable."
      ))
      safe_pivot_compute_from_config(
        the_data(), config,
        missing_label = s$missing_label,
        show_missing_category = s$show_missing_category,
        respect_factor_order = s$respect_factor_order,
        totals = totals %||% c("row", "col")[c(isTRUE(s$show_row_totals), isTRUE(s$show_col_totals))]
      )
    })

    write <- list(
      csv = safe_pivot_write_csv,
      rds = safe_pivot_write_rds,
      rdata = safe_pivot_write_rdata,
      xlsx = function(x, file) {
        s <- settings()
        safe_pivot_write_xlsx(
          x, file,
          include_conditional_format = if (!isTRUE(s$conditional_format)) FALSE,
          conditional_format_mode = s$conditional_format_mode,
          heatmap_palette = s$heatmap_palette,
          high_threshold = s$high_threshold,
          low_threshold = s$low_threshold,
          numeric_digits = s$numeric_digits
        )
      }
    )
    lapply(names(write), function(f) {
      extension <- if (f == "rdata") "RData" else f
      output[[f]] <- shiny::downloadHandler(
        filename = function() paste0(now(file_name), ".", extension),
        content = function(file) write[[f]](result(), file)
      )
    })

    result
  })
}

safe_pivot_need_shiny <- function() {
  if (!requireNamespace("shiny", quietly = TRUE)) {
    stop("This function needs the package 'shiny'.", call. = FALSE)
  }
}
