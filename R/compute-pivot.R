# ============================================================
# compute-pivot.R
# The pivot table in R: checks, computation, long and wide results.
# ============================================================

#' Compute a pivot table in R
#'
#' Gives the table that [safePivot()] shows for the same settings: the same
#' rows and columns, in the same order, with the same values.
#'
#' @param data A data frame.
#' @param rows,cols Names of the row and column variables.
#' @param vals Name of the value variable. Not needed for `"Count"` and the
#'   count fractions.
#' @param aggregator Aggregator name; see [safePivot-aggregators].
#' @param missing_label Label for missing categorical values. Text equal to
#'   this label is a missing value too.
#' @param show_missing_category Show missing text, factor levels and dates as a
#'   category with the name `missing_label`? If `FALSE` they form an `NA` group.
#' @param respect_factor_order Order factors by their levels? If `FALSE` they
#'   are ordered as text.
#'
#' @section What counts as missing, a number, and zero:
#' * Missing: `NA`, `NaN`, blank text, the texts `"NA"`, `"NaN"`, `"null"`,
#'   `"undefined"` and `"-"`, and `missing_label`.
#' * Numbers: finite numbers, logical values (0 and 1), and text or factor
#'   labels that hold a number. A factor counts by its labels, not by its level
#'   codes. `Inf` is a value but not a number. Dates are not numbers: numeric
#'   summaries of them are `NA`, with a warning.
#' * Zero: exactly 0.
#'
#' @section Empty, missing and zero:
#' A combination of row and column without records is `NA` in `wide` and absent
#' from `long`. A record whose value is missing counts in `"N missing"`. A cell
#' without numbers has no numeric summary, no percentage of zeros and no
#' fraction of a sum: these are `NA`, never 0. Percentages run from 0 to 100.
#'
#' @section Order and names:
#' Groups come in the order of the factor levels, then numbers, then text with
#' the numbers in it read as numbers (`a1`, `a2`, `a10`), then `NA`. The columns
#' of `wide` are named by the values of the column variables, joined by
#' `" | "`; a name that is already taken gets a suffix (`.1`, `.2`).
#'
#' @return A list with
#' * `long`: a data frame with one line per cell that has records, holding the
#'   row and column variables and `.value`;
#' * `wide`: a data frame laid out as the table on screen;
#' * `config`: the settings used.
#'
#' @seealso [safe_pivot_compute_from_config()] for the state of a widget in
#'   Shiny, [safe_pivot_write_xlsx()] and [safe_pivot_write_csv()] for export.
#'
#' @examples
#' safe_pivot_compute(mtcars, rows = "cyl", cols = "gear", vals = "mpg",
#'                    aggregator = "Mean")$wide
#'
#' # Missing is not zero: B has one missing value, C no record at all.
#' d <- data.frame(plot = c("A", "A", "B"), site = c("x", "y", "x"),
#'                 yield = c(0, 5, NA))
#' safe_pivot_compute(d, "plot", "site", "yield", "N zero")$wide
#' safe_pivot_compute(d, "plot", "site", "yield", "N missing")$wide
#'
#' @export
safe_pivot_compute <- function(
    data,
    rows = NULL,
    cols = NULL,
    vals = NULL,
    aggregator = "Median",
    missing_label = "(Missing)",
    show_missing_category = TRUE,
    respect_factor_order = TRUE
) {
  data <- safe_pivot_as_data(data)
  aggregator <- safe_pivot_check_aggregator(aggregator)
  spec <- safe_pivot_aggregator_spec(aggregator)
  rows <- safe_pivot_vars(rows, data, "rows")
  cols <- safe_pivot_vars(cols, data, "cols")
  vals <- safe_pivot_vars(vals, data, "vals")

  if (spec$needs_value && length(vals) == 0) {
    stop("`vals` is required for aggregator '", aggregator, "'.", call. = FALSE)
  }

  classify <- function(nm) {
    safe_pivot_column(data[[nm]], missing_label, show_missing_category, respect_factor_order)
  }
  vars <- unique(c(rows, cols, if (spec$needs_value) vals[[1]]))
  columns <- stats::setNames(lapply(vars, classify), vars)

  value <- if (spec$needs_value) columns[[vals[[1]]]]
  if (!is.null(value) && value$is_date && spec$format != "text" &&
      (spec$family == "stat" || spec$measure %in% c("zero", "non_zero", "sum"))) {
    warning("Dates are not numbers: '", aggregator, "' of `", vals[[1]], "` is NA.",
            call. = FALSE)
  }

  row <- safe_pivot_groups(columns[rows], nrow(data))
  col <- safe_pivot_groups(columns[cols], nrow(data))
  cells <- safe_pivot_cells(value, row, col, spec)

  res <- list(
    long = safe_pivot_long(columns, rows, cols, row, col, cells),
    wide = safe_pivot_wide(columns, rows, cols, row, col, cells),
    config = list(rows = rows, cols = cols, vals = vals, aggregator = aggregator)
  )
  class(res) <- "safe_pivot"
  res
}

# The values of the grouping variables `vars`, one line per group.
safe_pivot_group_values <- function(columns, vars, groups) {
  out <- lapply(columns[vars], function(col) col$show[col$code[groups$first]])
  safe_pivot_data_frame(out, vars, groups$n)
}

# data.frame() without any change of names or types.
safe_pivot_data_frame <- function(x, names, n) {
  x <- unname(x)
  names(x) <- names
  structure(x, row.names = seq_len(n), class = "data.frame")
}

safe_pivot_long <- function(columns, rows, cols, row, col, cells) {
  by_row <- safe_pivot_group_values(columns, rows, row)
  by_col <- safe_pivot_group_values(columns, setdiff(cols, rows), col)
  parts <- c(
    lapply(by_row, function(x) x[cells$row]),
    lapply(by_col, function(x) x[cells$col]),
    list(cells$value)
  )
  vars <- c(names(by_row), names(by_col))
  # A variable may itself be called .value.
  safe_pivot_data_frame(parts, make.unique(c(vars, ".value")), length(cells$value))
}

safe_pivot_wide <- function(columns, rows, cols, row, col, cells) {
  by_row <- safe_pivot_group_values(columns, rows, row)
  m <- matrix(cells$value[NA_integer_], row$n, col$n)
  m[cbind(cells$row, cells$col)] <- cells$value
  blocks <- lapply(seq_len(col$n), function(j) m[, j])
  labels <- if (length(cols)) safe_pivot_column_names(columns[cols], col) else ".value"
  safe_pivot_data_frame(c(as.list(by_row), blocks), make.unique(c(rows, labels)), row$n)
}

# Names of the wide columns: the labels of the column variables.
safe_pivot_column_names <- function(columns, groups) {
  parts <- lapply(columns, function(col) {
    label <- col$label[col$code[groups$first]]
    if (is.logical(col$show)) label <- toupper(label)
    label[is.na(label)] <- "NA"
    label[!nzchar(label)] <- "(blank)"
    label
  })
  do.call(paste, c(unname(parts), sep = " | "))
}

#' Compute pivot result from a Shiny safePivot config
#'
#' Rows, columns, values, aggregator, and filters are read from `config`
#' exactly as the browser sent them. The `default_*` arguments are only used
#' when `config` is `NULL` (before the widget has reported its state), so
#' clearing a field in the browser gives an empty field here too.
#'
#' Filters follow PivotTable.js: `exclusions` and `inclusions` are named lists
#' of values per variable. A row is dropped when its value is listed in
#' `exclusions`, or when its variable has `inclusions` and the value is not
#' listed there. Variables not present in `data` are ignored. Numbers are
#' compared as numbers. Missing values match `missing_label` for categorical
#' variables and `"null"` otherwise.
#'
#' @param data A data frame.
#' @param config A pivot configuration object, usually `input$<outputId>_config`.
#' @param default_rows Default row variables used when `config` is `NULL`.
#' @param default_cols Default column variables used when `config` is `NULL`.
#' @param default_vals Default value variable used when `config` is `NULL`.
#' @param default_aggregator Default aggregator used when `config` is `NULL`,
#'   or when `config` has no aggregator.
#' @param default_inclusions,default_exclusions Default filters used when
#'   `config` is `NULL`. Use the same values passed to `safePivot()`.
#' @inheritParams safe_pivot_compute
#'
#' @return As [safe_pivot_compute()]. `config` also holds the `inclusions` and
#'   `exclusions` that were applied, and the `renderer` on screen.
#'
#' @examples
#' res <- safe_pivot_compute_from_config(
#'   iris,
#'   config = NULL,
#'   default_rows = "Species",
#'   default_vals = "Sepal.Length",
#'   default_aggregator = "Median"
#' )
#'
#' res <- safe_pivot_compute_from_config(
#'   iris,
#'   config = list(
#'     rows = list("Species"),
#'     vals = list("Sepal.Length"),
#'     aggregatorName = "Mean",
#'     exclusions = list(Species = list("setosa"))
#'   )
#' )
#'
#' @export
safe_pivot_compute_from_config <- function(
    data,
    config,
    default_rows = NULL,
    default_cols = NULL,
    default_vals = NULL,
    default_aggregator = "Median",
    default_inclusions = NULL,
    default_exclusions = NULL,
    missing_label = "(Missing)",
    show_missing_category = TRUE,
    respect_factor_order = TRUE
) {
  data <- safe_pivot_as_data(data)

  if (is.null(config)) {
    config <- list(
      rows = default_rows,
      cols = default_cols,
      vals = default_vals,
      aggregatorName = default_aggregator,
      inclusions = safe_pivot_clean_filters(default_inclusions, "default_inclusions"),
      exclusions = safe_pivot_clean_filters(default_exclusions, "default_exclusions")
    )
  }
  # An empty field means the user cleared it: it is not refilled from the
  # defaults. Only the aggregator can never be empty.
  aggregator <- unlist(config$aggregatorName)
  if (length(aggregator) == 0 || is.na(aggregator[[1]])) aggregator <- default_aggregator
  inclusions <- safe_pivot_clean_filters(config$inclusions, "config$inclusions")
  exclusions <- safe_pivot_clean_filters(config$exclusions, "config$exclusions")

  keep <- safe_pivot_filter_rows(
    data, inclusions, exclusions,
    missing_label = missing_label,
    show_missing_category = show_missing_category,
    respect_factor_order = respect_factor_order
  )

  res <- safe_pivot_compute(
    data[keep, , drop = FALSE],
    rows = config$rows,
    cols = config$cols,
    vals = config$vals,
    aggregator = aggregator,
    missing_label = missing_label,
    show_missing_category = show_missing_category,
    respect_factor_order = respect_factor_order
  )

  res$config$inclusions <- inclusions
  res$config$exclusions <- exclusions
  res$config$renderer <- unlist(config$rendererName)
  res
}
