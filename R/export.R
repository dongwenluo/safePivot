# ============================================================
# export.R
# Write pivot results to files.
# ============================================================

#' Write a pivot result to CSV
#'
#' @param pivot_result A result of [safe_pivot_compute()] or
#'   [safe_pivot_compute_from_config()].
#' @param file Output file path.
#' @param which Which result table to write: `"wide"` or `"long"`.
#'
#' @return Invisibly returns `file`.
#'
#' @examples
#' res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean")
#' file <- tempfile(fileext = ".csv")
#' safe_pivot_write_csv(res, file)
#' read.csv(file, check.names = FALSE)
#'
#' @export
safe_pivot_write_csv <- function(pivot_result, file, which = c("wide", "long")) {
  which <- match.arg(which)
  utils::write.csv(pivot_result[[which]], file = file, row.names = FALSE)
  invisible(file)
}

# Place of each value between the lowest and the highest (0 to 1), NA for
# empty cells and when all values are equal: then nothing is high or low.
safe_pivot_scale <- function(x) {
  ok <- is.finite(x)
  if (!any(ok)) {
    return(rep(NA_real_, length(x)))
  }
  low <- min(x[ok])
  high <- max(x[ok])
  if (low == high) {
    return(rep(NA_real_, length(x)))
  }
  ifelse(ok, (x - low) / (high - low), NA_real_)
}

# Heatmap colours, as lib.heatmapScale() in format.js; NA stays NA.
safe_pivot_heat_colours <- function(t, palette) {
  rgb <- grDevices::col2rgb(safe_pivot_palettes[[palette]])
  out <- rep(NA_character_, length(t))
  ok <- !is.na(t)
  upper <- t[ok] > 0.5
  from <- rgb[, 1 + upper, drop = FALSE]
  to <- rgb[, 2 + upper, drop = FALSE]
  part <- 2 * t[ok] - upper
  mixed <- round(from + (to - from) * rep(part, each = 3))
  out[ok] <- grDevices::rgb(mixed[1, ], mixed[2, ], mixed[3, ], maxColorValue = 255)
  out
}

# Number format of an aggregator, as shown on screen. Percentages are kept as
# 0 to 100, the numbers of the R result, with the sign added by the format.
safe_pivot_xlsx_format <- function(aggregator, digits) {
  spec <- if (length(aggregator)) safe_pivot_aggregator_spec(aggregator)
  if (is.null(spec)) {
    return("GENERAL")
  }
  switch(
    spec$format,
    integer = "0",
    percent = '0.0"%"',
    number = if (digits > 0) paste0("0.", strrep("0", digits)) else "0",
    "GENERAL"
  )
}

# Fill, font colour and weight of every cell of one block of values.
# `values` is a numeric matrix, `empty` marks its cells without a value.
# Returns three matrices of the same size; NA means "leave as it is".
safe_pivot_cell_styles <- function(values, empty, total_row, total_col, opts) {
  fill <- colour <- matrix(NA_character_, nrow(values), ncol(values))
  bold <- matrix(FALSE, nrow(values), ncol(values))
  i <- setdiff(seq_len(nrow(values)), total_row)
  j <- setdiff(seq_len(ncol(values)), total_col)

  fill[total_row, ] <- fill[, total_col] <- opts$total_fill
  bold[total_row, ] <- bold[, total_col] <- TRUE

  if (opts$heatmap) {
    paint <- function(i, j) {
      heat <- safe_pivot_heat_colours(safe_pivot_scale(as.vector(values[i, j])), opts$palette)
      fill[i, j][!is.na(heat)] <<- heat[!is.na(heat)]
    }
    switch(
      opts$scope,
      table = paint(i, j),
      row = for (k in i) paint(k, j),
      col = for (k in j) paint(i, k)
    )
    # As on screen, totals have a scale of their own.
    for (k in total_col) paint(i, k)
    for (k in total_row) paint(k, j)
  }

  if (opts$mode != "none") {
    x <- values[i, j, drop = FALSE]
    t <- matrix(safe_pivot_scale(as.vector(x)), nrow(x), ncol(x))
    mark <- function(which, fill_with, colour_with, bold_with = TRUE) {
      which <- which & !is.na(which)
      fill[i, j][which] <<- fill_with
      colour[i, j][which] <<- colour_with
      bold[i, j][which] <<- bold_with
    }
    if (opts$mode %in% c("value", "both")) {
      mark(t <= opts$low, opts$low_fill, "#1E3A8A")
      mark(t >= opts$high, opts$high_fill, "#111827")
    }
    if (opts$mode %in% c("data_quality", "both")) {
      mark(x == 0, opts$zero_fill, "#78350F")
    }
    mark(empty[i, j, drop = FALSE], opts$empty_fill, "#6B7280", FALSE)
  }

  list(fill = fill, colour = colour, bold = bold)
}

#' Write a pivot result to an Excel workbook
#'
#' Writes the wide table with the number formats and colours of the screen.
#' Needs the package openxlsx.
#'
#' @param x A result of [safe_pivot_compute()] or
#'   [safe_pivot_compute_from_config()], or a data frame.
#' @param file Output `.xlsx` file path.
#' @param sheet Worksheet name.
#' @param include_heatmap,include_conditional_format Colour the cells as a
#'   heatmap, and mark high, low, zero and empty cells? `NULL` (the default)
#'   does as the screen did, when `x` comes from a widget: a heatmap for the
#'   heatmap renderers, marks for the others. Without a widget, both.
#' @param conditional_format_mode One of `"none"`, `"value"`,
#'   `"data_quality"`, or `"both"`; see [safePivot()].
#' @param heatmap_palette Heatmap palette. One of `"blue"`, `"yellow_orange"`,
#'   `"green"`, `"green_red"`, or `"blue_white_red"`.
#' @param high_threshold,low_threshold Relative thresholds from 0 to 1 for
#'   high and low values.
#' @param empty_fill,zero_fill,high_fill,low_fill Fill colours of cells without
#'   a value, of zeros, and of high and low values.
#' @param overwrite Whether to overwrite an existing file.
#' @param heatmap_scope Scale the heatmap colours over the whole `"table"`,
#'   within each `"row"`, or within each `"col"`umn. `NULL` (the default)
#'   follows the renderer on screen, else the whole table.
#' @param numeric_digits Number of decimals shown for numbers. The cells keep
#'   their full precision.
#'
#' @details
#' Percentages are written as numbers from 0 to 100 with a percent sign in the
#' format. With several value variables, each has its own colour scale. Totals
#' are bold; in a heatmap they are coloured on their own scale.
#'
#' @return Invisibly returns `file`.
#'
#' @examplesIf requireNamespace("openxlsx", quietly = TRUE)
#' res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean", totals = TRUE)
#' file <- tempfile(fileext = ".xlsx")
#' safe_pivot_write_xlsx(res, file, heatmap_scope = "row", heatmap_palette = "green")
#'
#' @export
safe_pivot_write_xlsx <- function(
    x,
    file,
    sheet = "safePivot",
    include_heatmap = NULL,
    include_conditional_format = NULL,
    conditional_format_mode = "both",
    heatmap_palette = "blue_white_red",
    high_threshold = 0.85,
    low_threshold = 0.15,
    empty_fill = "#E5E7EB",
    zero_fill = "#FEF3C7",
    high_fill = "#FFF7ED",
    low_fill = "#EFF6FF",
    overwrite = TRUE,
    heatmap_scope = NULL,
    numeric_digits = 3
) {
  if (is.data.frame(x)) {
    dat <- x
    config <- list()
  } else if (is.list(x) && is.data.frame(x$wide)) {
    dat <- x$wide
    config <- x$config
  } else {
    stop("`x` must be a data frame or a result from safe_pivot_compute().", call. = FALSE)
  }
  if (nrow(dat) == 0) {
    stop("Cannot write an empty pivot table to xlsx.", call. = FALSE)
  }
  if (!requireNamespace("openxlsx", quietly = TRUE)) {
    stop("Package 'openxlsx' is required to write xlsx files.", call. = FALSE)
  }

  safe_pivot_check_thresholds(high_threshold, low_threshold)
  mode <- safe_pivot_check_choice(
    conditional_format_mode, safe_pivot_format_modes, "conditional_format_mode"
  )
  palette <- safe_pivot_check_choice(heatmap_palette, names(safe_pivot_palettes), "heatmap_palette")
  digits <- safe_pivot_check_digits(numeric_digits)

  # What was on screen: the name of the scope for a heatmap, else NA.
  renderer <- config$renderer
  on_screen <- if (length(renderer)) {
    names(safe_pivot_heatmap_renderers)[match(renderer, safe_pivot_heatmap_renderers)]
  }
  scope <- heatmap_scope %||% if (length(on_screen) && !is.na(on_screen)) on_screen else "table"
  scope <- safe_pivot_check_choice(scope, names(safe_pivot_heatmap_renderers), "heatmap_scope")
  heatmap <- include_heatmap %||% (is.null(on_screen) || !is.na(on_screen))
  marks <- include_conditional_format %||% (is.null(on_screen) || is.na(on_screen))

  opts <- list(
    heatmap = isTRUE(heatmap), scope = scope, palette = palette,
    mode = if (isTRUE(marks)) mode else "none", high = high_threshold, low = low_threshold,
    empty_fill = empty_fill, zero_fill = zero_fill, high_fill = high_fill, low_fill = low_fill,
    total_fill = "#EEF2F7"
  )

  # Results saved by 0.2.0 have no layout.
  layout <- x$layout
  if (is.data.frame(x) || is.null(layout)) {
    row_cols <- which(names(dat) %in% config$rows)
    layout <- list(
      row_cols = row_cols, blocks = list(setdiff(seq_along(dat), row_cols)),
      total_cols = integer(), total_row = integer()
    )
  }

  dat <- as.data.frame(dat)
  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, sheet)
  openxlsx::writeData(
    wb, sheet, dat, keepNA = FALSE,
    headerStyle = openxlsx::createStyle(
      fgFill = "#E8F0F0", fontColour = "#111827", textDecoration = "bold", halign = "center"
    )
  )
  openxlsx::freezePane(
    wb, sheet, firstActiveRow = 2, firstActiveCol = max(length(layout$row_cols), 1) + 1
  )
  openxlsx::setColWidths(wb, sheet, cols = seq_along(dat), widths = "auto")

  format <- safe_pivot_xlsx_format(config$aggregator, digits)
  for (k in seq_along(layout$blocks)) {
    at <- c(layout$blocks[[k]], layout$total_cols[k][length(layout$total_cols) > 0])
    safe_pivot_xlsx_style_block(
      wb, sheet, dat, at, layout$total_row,
      total_col = which(at %in% layout$total_cols), format = format, opts = opts
    )
  }
  if (length(layout$total_row) && length(layout$row_cols)) {
    openxlsx::addStyle(
      wb, sheet, openxlsx::createStyle(fgFill = opts$total_fill, textDecoration = "bold"),
      rows = layout$total_row + 1, cols = layout$row_cols, gridExpand = TRUE
    )
  }

  openxlsx::saveWorkbook(wb, file, overwrite = overwrite)
  invisible(file)
}

# Style the columns `at` of the sheet: one call per distinct style, not per cell.
safe_pivot_xlsx_style_block <- function(wb, sheet, dat, at, total_row, total_col, format, opts) {
  if (length(at) == 0) {
    return(invisible())
  }
  n <- nrow(dat)
  # Text and dates are not coloured by size, also when they look like numbers.
  number <- function(x) if (is.numeric(x)) as.numeric(x) else rep(NA_real_, n)
  blank <- function(x) if (is.character(x)) is.na(x) | !nzchar(trimws(x)) else is.na(x)
  values <- matrix(unlist(lapply(dat[at], number), use.names = FALSE), n)
  empty <- matrix(unlist(lapply(dat[at], blank), use.names = FALSE), n)

  s <- safe_pivot_cell_styles(values, empty, total_row, total_col, opts)
  format <- rep(ifelse(vapply(dat[at], is.numeric, NA), format, "GENERAL"), each = n)
  key <- paste(s$fill, s$colour, s$bold, format)

  for (cells in split(seq_along(key), key)) {
    first <- cells[[1]]
    if (is.na(s$fill[first]) && !s$bold[first] && format[first] == "GENERAL") next
    openxlsx::addStyle(
      wb, sheet,
      openxlsx::createStyle(
        fgFill = if (!is.na(s$fill[first])) s$fill[first],
        fontColour = if (!is.na(s$colour[first])) s$colour[first],
        textDecoration = if (s$bold[first]) "bold",
        numFmt = format[first]
      ),
      rows = row(values)[cells] + 1, cols = at[col(values)[cells]]
    )
  }
}

#' Write a pivot result to RDS or RData
#'
#' @inheritParams safe_pivot_write_csv
#' @param object_name Name of the object saved inside the `.RData` file.
#'
#' @return Invisibly returns `file`.
#'
#' @examples
#' res <- safe_pivot_compute(iris, "Species", vals = "Sepal.Length", aggregator = "Mean")
#' file <- tempfile(fileext = ".rds")
#' safe_pivot_write_rds(res, file)
#' readRDS(file)$wide
#'
#' @export
safe_pivot_write_rds <- function(pivot_result, file) {
  saveRDS(pivot_result, file = file)
  invisible(file)
}

#' @rdname safe_pivot_write_rds
#' @export
safe_pivot_write_rdata <- function(
    pivot_result,
    file,
    object_name = "pivot_result"
) {
  env <- new.env(parent = emptyenv())
  assign(object_name, pivot_result, envir = env)
  save(list = object_name, file = file, envir = env)
  invisible(file)
}
