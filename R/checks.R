# ============================================================
# checks.R
# Argument checks and allowed values, shared by the widget, the
# computations and the Excel export.
# ============================================================

# Low, middle and high colour of each heatmap palette.
safe_pivot_palettes <- list(
  blue = c("#f7fbff", "#c6dbef", "#6baed6"),
  yellow_orange = c("#ffffe5", "#fee391", "#fdae6b"),
  green = c("#f7fcf5", "#c7e9c0", "#74c476"),
  blue_white_red = c("#7777ff", "#ffffff", "#ff7777"),
  green_red = c("#d1fae5", "#fff7ed", "#f87171")
)

safe_pivot_format_modes <- c("none", "value", "data_quality", "both")

safe_pivot_heatmap_renderers <- c(
  table = "Heatmap", row = "Row Heatmap", col = "Col Heatmap"
)

safe_pivot_chart_renderers <- c(
  "Bar Chart", "Stacked Bar Chart", "Horizontal Bar Chart",
  "Horizontal Stacked Bar Chart", "Line Chart", "Area Chart", "Scatter Chart",
  "Multiple Pie Chart"
)

safe_pivot_renderers <- c(
  "Table", unname(safe_pivot_heatmap_renderers), safe_pivot_chart_renderers
)

# One value out of `choices`, or a clear error.
safe_pivot_check_choice <- function(x, choices, arg) {
  if (length(x) != 1 || is.na(x) || !as.character(x) %in% choices) {
    stop(
      "Unsupported ", arg, ": ", if (length(x)) paste(x, collapse = ", ") else "NULL",
      ". Supported values are: ", paste(choices, collapse = ", "), ".",
      call. = FALSE
    )
  }
  as.character(x)
}

safe_pivot_check_aggregator <- function(aggregator) {
  if (length(aggregator) == 1) aggregator <- safe_pivot_normalize_aggregator(aggregator)
  safe_pivot_check_choice(aggregator, safe_pivot_aggregator_registry()$name, "aggregator")
}

safe_pivot_check_thresholds <- function(high, low) {
  check <- function(x, arg) {
    if (!is.numeric(x) || length(x) != 1 || is.na(x) || x < 0 || x > 1) {
      stop("`", arg, "` must be a single number between 0 and 1.", call. = FALSE)
    }
  }
  check(high, "high_threshold")
  check(low, "low_threshold")
  if (low >= high) {
    stop("`low_threshold` must be smaller than `high_threshold`.", call. = FALSE)
  }
}

# `x` is a named list of arguments.
safe_pivot_check_positive <- function(x) {
  for (arg in names(x)) {
    v <- x[[arg]]
    if (!is.numeric(v) || length(v) != 1 || is.na(v) || v <= 0) {
      stop("`", arg, "` must be a single positive number.", call. = FALSE)
    }
  }
}

safe_pivot_check_digits <- function(x) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x) || x < 0 || x > 15 || x != round(x)) {
    stop("`numeric_digits` must be a whole number from 0 to 15.", call. = FALSE)
  }
  as.integer(x)
}

# A named list, or NULL.
safe_pivot_check_named_list <- function(x, arg) {
  if (is.null(x) || length(x) == 0) {
    return(list())
  }
  if (!is.list(x) || is.null(names(x)) || any(is.na(names(x)) | !nzchar(names(x)))) {
    stop("`", arg, "` must be NULL or a named list.", call. = FALSE)
  }
  x
}

# Variable names, as given in R or sent by Shiny. Names are matched exactly
# first; outer spaces are only ignored when that finds nothing.
safe_pivot_vars <- function(x, data, arg) {
  x <- as.character(unlist(x, use.names = FALSE))
  x <- x[!is.na(x) & nzchar(trimws(x))]
  exact <- x %in% names(data)
  x[!exact] <- trimws(x[!exact])

  unknown <- setdiff(x, names(data))
  if (length(unknown)) {
    stop("`", arg, "` contains unknown column(s): ", paste(unknown, collapse = ", "),
         call. = FALSE)
  }
  unique(x)
}
