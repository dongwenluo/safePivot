# ============================================================
# safePivot.R
# The htmlwidget.
# ============================================================

# JavaScript and CSS of the widget. Versions are those of the bundled files;
# inst/COPYRIGHTS lists their authors and licences.
safePivot_dependencies <- function() {
  lib <- function(name, version, dir, script = NULL, stylesheet = NULL) {
    htmltools::htmlDependency(
      name = name,
      version = version,
      src = c(file = file.path("htmlwidgets/lib", dir)),
      package = "safePivot",
      script = script,
      stylesheet = stylesheet,
      all_files = FALSE
    )
  }

  list(
    lib("jquery", "3.7.1", "jquery", "jquery-3.7.1.min.js"),
    lib("jquery-ui", "1.14.2", "jquery-ui", "jquery-ui.min.js", "jquery-ui.min.css"),
    lib("pivottable", "2.23.0", "pivottable", "pivot.min.js", "pivot.min.css"),
    lib("plotly-basic", "4.4.0", "plotly", "plotly-basic.min.js"),
    lib(
      "safePivot-parts", as.character(utils::packageVersion("safePivot")), "safePivot",
      c("values.js", "aggregators.js", "format.js", "charts.js"), "safePivot.css"
    )
  )
}

#' Safe drag-and-drop pivot table htmlwidget
#'
#' Create an interactive drag-and-drop pivot table using PivotTable.js,
#' with safer numeric aggregators, missing-value handling, factor-level
#' ordering, heatmap renderers, conditional formatting, and Shiny support.
#'
#' @param data A data frame.
#' @param rows Character vector of initial row variables.
#' @param cols Character vector of initial column variables.
#' @param vals Name of the initial value variable. The widget shows one value
#'   variable at a time: of several, the first (with a message).
#' @param aggregator Initial aggregator; see [safePivot-aggregators].
#' @param renderer Initial renderer. One of `"Table"`, `"Heatmap"`,
#'   `"Row Heatmap"`, `"Col Heatmap"`, `"Bar Chart"`,
#'   `"Stacked Bar Chart"`, `"Horizontal Bar Chart"`,
#'   `"Horizontal Stacked Bar Chart"`, `"Line Chart"`, `"Area Chart"`,
#'   or `"Scatter Chart"`.
#' @inheritParams safe_pivot_compute
#' @param numeric_digits Number of decimals shown (0 to 15).
#' @param show_row_totals Whether to show row totals in table renderers.
#' @param show_col_totals Whether to show column totals in table renderers.
#' @param heatmap_palette Heatmap palette. One of `"blue"`, `"yellow_orange"`,
#'   `"green"`, `"blue_white_red"`, or `"green_red"`.
#' @param show_type_badges Whether to show small data-type badges beside
#'   draggable variable names in the pivot UI.
#' @param conditional_format Whether to apply browser-side conditional
#'   formatting to pivot table cells.
#' @param conditional_format_mode Conditional formatting mode. One of
#'   `"none"`, `"value"`, `"data_quality"`, or `"both"`.
#'   `"none"` applies no extra formatting. `"value"` highlights high and
#'   low values, `"data_quality"` highlights cells that are exactly zero, and
#'   `"both"` does both. With all but `"none"`, cells with nothing to show are
#'   hatched.
#' @param high_threshold Relative threshold for high-value cell formatting.
#'   Values are scaled from 0 to 1 within the displayed pivot table.
#' @param low_threshold Relative threshold for low-value cell formatting.
#'   Values are scaled from 0 to 1 within the displayed pivot table.
#' @param ui_font_size,pill_font_size,table_font_size,badge_font_size Font sizes
#'   used by the browser UI, draggable variable pills, pivot table, and type badges.
#' @param plot_default_height,plot_min_height,plot_max_width Default Plotly chart
#'   sizing controls used by chart renderers.
#' @param plot_font_size,plot_title_size,axis_title_size,axis_tick_size,legend_font_size
#'   Font sizes used by Plotly chart renderers.
#' @param plotly_layout Optional named list of Plotly layout values merged into
#'   the default chart layout. Your values win, also for titles:
#'   `list(title = "My title", yaxis = list(title = "Yield (t/ha)"))`.
#' @param plotly_config Optional named list of Plotly config values merged into
#'   the default chart config.
#' @param max_rows Maximum number of rows allowed for browser-side pivoting.
#' @param unused_layout Where variables not yet used are listed: `"top"` (a
#'   row above the table), `"left"` (a column beside the table), or `"auto"`
#'   (the default), which uses the left column when the variable pills would
#'   not fit in one row of roughly 800px. Use `"left"` for wide data so the
#'   page does not become very wide.
#' @param inclusions,exclusions Optional starting filters, as named lists of
#'   values per variable (the same format PivotTable.js uses), for example
#'   `exclusions = list(Species = "setosa")`. A value in `exclusions` starts
#'   unticked in that variable's filter box; when a variable has `inclusions`,
#'   only those values start ticked. Missing values are written as
#'   `missing_label` for categorical variables and `"null"` otherwise. Pass the
#'   same lists as `default_inclusions` / `default_exclusions` to
#'   `safe_pivot_compute_from_config()` so R matches the browser before the
#'   widget reports its state.
#' @param width Widget width.
#' @param height Widget height.
#'
#' @return An htmlwidget object.
#'
#' @examples
#' if (interactive()) {
#'   safePivot(
#'     iris,
#'     rows = "Species",
#'     vals = "Sepal.Length",
#'     aggregator = "Median",
#'     renderer = "Heatmap"
#'   )
#' }
#'
#' @export
safePivot <- function(
    data,
    rows = NULL,
    cols = NULL,
    vals = NULL,
    aggregator = "Count",
    renderer = "Table",
    missing_label = "(Missing)",
    show_missing_category = TRUE,
    respect_factor_order = TRUE,
    numeric_digits = 3,
    show_row_totals = TRUE,
    show_col_totals = TRUE,
    heatmap_palette = "green",
    show_type_badges = TRUE,
    conditional_format = TRUE,
    conditional_format_mode = "both",
    high_threshold = 0.85,
    low_threshold = 0.15,
    ui_font_size = 14,
    pill_font_size = 14,
    table_font_size = 15,
    badge_font_size = 11,
    plot_default_height = 620,
    plot_min_height = 520,
    plot_max_width = 1150,
    plot_font_size = 16,
    plot_title_size = 20,
    axis_title_size = 16,
    axis_tick_size = 14,
    legend_font_size = 14,
    plotly_layout = NULL,
    plotly_config = NULL,
    max_rows = 100000,
    unused_layout = c("auto", "left", "top"),
    inclusions = NULL,
    exclusions = NULL,
    width = "100%",
    height = NULL
) {
  data <- safe_pivot_as_data(data)

  if (nrow(data) > max_rows) {
    stop(
      "Too many rows for browser-side pivot table (", nrow(data), ", `max_rows` is ",
      max_rows, "). Please filter or summarise first.",
      call. = FALSE
    )
  }

  rows <- safe_pivot_vars(rows, data, "rows")
  cols <- safe_pivot_vars(cols, data, "cols")
  vals <- safe_pivot_vars(vals, data, "vals")
  if (length(vals) > 1) {
    message("The widget shows one value variable at a time: `", vals[[1]], "`. ",
            "safe_pivot_compute() gives a table with all of them.")
    vals <- vals[1]
  }
  aggregator <- safe_pivot_check_aggregator(aggregator)
  if (identical(renderer, "Multiple Pie Chart")) {
    stop("The pie chart was removed in safePivot 0.3.0. Use `renderer = \"Stacked Bar Chart\"`; ",
         "for shares, with an aggregator such as \"Count as Fraction of Columns\".", call. = FALSE)
  }
  renderer <- safe_pivot_check_choice(renderer, safe_pivot_renderers, "renderer")
  heatmap_palette <- safe_pivot_check_choice(
    heatmap_palette, names(safe_pivot_palettes), "heatmap_palette"
  )
  conditional_format_mode <- safe_pivot_check_choice(
    conditional_format_mode, safe_pivot_format_modes, "conditional_format_mode"
  )
  unused_layout <- match.arg(unused_layout)
  numeric_digits <- safe_pivot_check_digits(numeric_digits)
  safe_pivot_check_thresholds(high_threshold, low_threshold)

  sizes <- list(
    ui_font_size = ui_font_size,
    pill_font_size = pill_font_size,
    table_font_size = table_font_size,
    badge_font_size = badge_font_size,
    plot_default_height = plot_default_height,
    plot_min_height = plot_min_height,
    plot_max_width = plot_max_width,
    plot_font_size = plot_font_size,
    plot_title_size = plot_title_size,
    axis_title_size = axis_title_size,
    axis_tick_size = axis_tick_size,
    legend_font_size = legend_font_size
  )
  safe_pivot_check_positive(sizes)
  plotly_layout <- safe_pivot_check_named_list(plotly_layout, "plotly_layout")
  plotly_config <- safe_pivot_check_named_list(plotly_config, "plotly_config")

  inclusions <- safe_pivot_clean_filters(inclusions, "inclusions")
  exclusions <- safe_pivot_clean_filters(exclusions, "exclusions")
  names(inclusions) <- safe_pivot_vars(names(inclusions), data, "inclusions")
  names(exclusions) <- safe_pivot_vars(names(exclusions), data, "exclusions")

  columns <- lapply(names(data), function(nm) {
    c(
      list(name = nm),
      safe_pivot_encode_column(data[[nm]], missing_label, show_missing_category,
                               respect_factor_order)
    )
  })

  x <- c(
    list(
      data = list(n = nrow(data), columns = columns),
      rows = rows,
      cols = cols,
      vals = vals,
      aggregator = aggregator,
      renderer = renderer,
      # as.list() keeps one-value filters as JSON arrays
      inclusions = lapply(inclusions, as.list),
      exclusions = lapply(exclusions, as.list),
      aggregator_info = safe_pivot_aggregator_info_for_js(),
      allowed_renderers = safe_pivot_renderers,
      variable_types = safe_pivot_variable_types(data),
      unused_attrs_vertical = safe_pivot_unused_vertical(names(data), unused_layout),
      numeric_digits = numeric_digits,
      show_row_totals = isTRUE(show_row_totals),
      show_col_totals = isTRUE(show_col_totals),
      show_type_badges = isTRUE(show_type_badges),
      heatmap_palette = heatmap_palette,
      heatmap_colours = safe_pivot_palettes[[heatmap_palette]],
      conditional_format = isTRUE(conditional_format),
      conditional_format_mode = conditional_format_mode,
      high_threshold = high_threshold,
      low_threshold = low_threshold,
      plotly_layout = plotly_layout,
      plotly_config = plotly_config
    ),
    sizes
  )
  # 15 significant digits: numbers R and the browser agree on (see values.R).
  attr(x, "TOJSON_ARGS") <- list(digits = 15)

  htmlwidgets::createWidget(
    name = "safePivot",
    x = x,
    width = width,
    height = height,
    package = "safePivot",
    dependencies = safePivot_dependencies(),
    sizingPolicy = htmlwidgets::sizingPolicy(
      defaultWidth = 1000,
      defaultHeight = 760,
      viewer.fill = TRUE,
      viewer.padding = 0,
      viewer.paneHeight = 760,
      browser.fill = TRUE,
      browser.padding = 0,
      browser.defaultHeight = 760,
      knitr.defaultWidth = 1000,
      knitr.defaultHeight = 760
    )
  )
}

# Should unused variables go in the left column?
# "auto": yes when the pills would not fit in one row of about 800px
# (each pill is roughly 8px per character plus 70px for padding and badge).
safe_pivot_unused_vertical <- function(var_names, unused_layout = "auto") {
  switch(
    unused_layout,
    left = TRUE,
    top = FALSE,
    auto = sum(nchar(var_names) * 8 + 70) > 800
  )
}
