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
#' @param vals Name of the value variable, or of several. Not needed for
#'   `"Count"` and the count fractions.
#' @param aggregator Aggregator name; see [safePivot-aggregators].
#' @param missing_label Label for missing categorical values. Text equal to
#'   this label is a missing value too.
#' @param show_missing_category Show missing text, factor levels and dates as a
#'   category with the name `missing_label`? If `FALSE` they form an `NA` group.
#' @param respect_factor_order Order factors by their levels? If `FALSE` they
#'   are ordered as text.
#' @param totals Add totals? `TRUE` for all; `"row"` for the total of each row
#'   (the last column of `wide`), `"col"` for the total of each column (the last
#'   row). Totals are computed from the records, not from the cells: the total
#'   of `"Mean"` is the mean of all records of that row.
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
#' @section Several value variables:
#' `long` gets a column `.variable`, and `wide` one block of columns per
#' variable, named `variable | column`. The widget shows one variable at a time.
#'
#' @return A list of class `safe_pivot` with
#' * `long`: a data frame with one line per cell that has records, holding the
#'   row and column variables and `.value`;
#' * `wide`: a data frame laid out as the table on screen. With `totals`, the
#'   last row and column are called `Totals`; the first row variable then becomes
#'   text, unless it is a factor;
#' * `totals`: `NULL`, or a list of data frames `row`, `col` and `grand`;
#' * `config`: the settings used;
#' * `layout`: which columns and rows of `wide` hold what, used for export.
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
#' # Totals, and two value variables.
#' safe_pivot_compute(mtcars, "cyl", "gear", c("mpg", "hp"), "Mean", totals = TRUE)$wide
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
    respect_factor_order = TRUE,
    totals = FALSE
) {
  safe_pivot_build(
    data, rows, cols, vals, aggregator, missing_label, show_missing_category,
    respect_factor_order, totals
  )
}

# safe_pivot_compute() plus the sort order chosen on screen.
safe_pivot_build <- function(data, rows, cols, vals, aggregator, missing_label,
                             show_missing_category, respect_factor_order, totals,
                             row_order = "key_a_to_z", col_order = "key_a_to_z") {
  data <- safe_pivot_as_data(data)
  aggregator <- safe_pivot_check_aggregator(aggregator)
  spec <- safe_pivot_aggregator_spec(aggregator)
  totals <- safe_pivot_check_totals(totals)
  rows <- safe_pivot_vars(rows, data, "rows")
  cols <- safe_pivot_vars(cols, data, "cols")
  vals <- safe_pivot_vars(vals, data, "vals")

  if (spec$needs_value && length(vals) == 0) {
    stop("`vals` is required for aggregator '", aggregator, "'.", call. = FALSE)
  }
  # Aggregators that need no value give one table, whatever `vals` holds.
  used <- if (spec$needs_value) vals else character()

  vars <- unique(c(rows, cols, used))
  columns <- lapply(vars, function(nm) {
    safe_pivot_column(data[[nm]], missing_label, show_missing_category, respect_factor_order)
  })
  names(columns) <- vars
  safe_pivot_warn_dates(columns[used], spec)

  all <- safe_pivot_groups(list(), nrow(data))
  row <- safe_pivot_groups(columns[rows], nrow(data))
  col <- safe_pivot_groups(columns[cols], nrow(data))

  # One set of cells per value variable (a single one if none is needed).
  # Totals are the same computation without the row or column groups.
  values <- if (length(used)) columns[used] else list(NULL)
  over <- function(row, col) lapply(values, safe_pivot_cells, row = row, col = col, spec = spec)
  long <- function(row, col, rows, cols) {
    safe_pivot_long(columns, rows, cols, row, col, over(row, col), if (length(used) > 1) used)
  }

  if (row_order != "key_a_to_z") row <- safe_pivot_reorder(row, over(row, all)[[1]]$value, row_order)
  if (col_order != "key_a_to_z") col <- safe_pivot_reorder(col, over(all, col)[[1]]$value, col_order)

  cells <- over(row, col)
  row_totals <- if ("row" %in% totals && length(cols)) over(row, all)
  col_totals <- if ("col" %in% totals && length(rows)) over(all, col)
  grand <- over(all, all)

  wide <- safe_pivot_wide(columns, rows, cols, row, col, cells, used, row_totals, col_totals, grand)

  res <- list(
    long = long(row, col, rows, cols),
    wide = wide$data,
    totals = if (length(totals)) {
      list(
        row = if ("row" %in% totals) long(row, all, rows, character()),
        col = if ("col" %in% totals) long(all, col, character(), cols),
        grand = long(all, all, character(), character())
      )
    },
    config = list(rows = rows, cols = cols, vals = vals, aggregator = aggregator),
    layout = wide$layout
  )
  class(res) <- "safe_pivot"
  res
}

# Renumber groups by their totals, as PivotTable.js does: empty totals are the
# lowest, and equal ones stay in the order of the records.
safe_pivot_reorder <- function(groups, total, order) {
  if (is.character(total)) total <- match(seq_along(total), safe_pivot_natural_order(total))
  total[is.na(total)] <- -Inf
  if (order == "value_z_to_a") total <- -total
  new <- order(total, groups$first)
  groups$id <- match(groups$id, new)
  groups$first <- groups$first[new]
  groups
}

safe_pivot_check_totals <- function(totals) {
  if (is.logical(totals) && length(totals) == 1 && !is.na(totals)) {
    return(if (totals) c("row", "col") else character())
  }
  if (!is.character(totals) || !all(totals %in% c("row", "col"))) {
    stop("`totals` must be TRUE, FALSE, \"row\", \"col\" or c(\"row\", \"col\").", call. = FALSE)
  }
  totals
}

# One warning, however many cells or variables.
safe_pivot_warn_dates <- function(columns, spec) {
  wants_numbers <- spec$family == "stat" || spec$measure %in% c("zero", "non_zero", "sum")
  dates <- names(columns)[vapply(columns, `[[`, NA, "is_date")]
  if (wants_numbers && length(dates)) {
    warning("Dates are not numbers, so '", spec$name, "' has no value for: ",
            paste(dates, collapse = ", "), call. = FALSE)
  }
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

# `cells` is a list with one element per value variable; `variables` holds
# their names when there are several.
safe_pivot_long <- function(columns, rows, cols, row, col, cells, variables) {
  by_row <- safe_pivot_group_values(columns, rows, row)
  by_col <- safe_pivot_group_values(columns, setdiff(cols, rows), col)
  # The same cells have records, whatever the value variable.
  at_row <- rep(cells[[1]]$row, length(cells))
  at_col <- rep(cells[[1]]$col, length(cells))

  parts <- c(
    lapply(by_row, function(x) x[at_row]),
    lapply(by_col, function(x) x[at_col]),
    if (length(variables)) list(rep(variables, each = length(cells[[1]]$row))),
    list(unlist(lapply(cells, `[[`, "value"), use.names = FALSE))
  )
  names <- c(names(by_row), names(by_col), if (length(variables)) ".variable", ".value")
  # A variable may itself be called .value.
  safe_pivot_data_frame(parts, make.unique(names), length(at_row))
}

safe_pivot_wide <- function(columns, rows, cols, row, col, cells, variables,
                            row_totals, col_totals, grand) {
  blank <- cells[[1]]$value[NA_integer_]
  labels <- if (length(cols)) safe_pivot_column_names(columns[cols], col)

  # One block of columns per value variable: cells, then the row totals.
  block <- function(k) {
    m <- matrix(blank, row$n, col$n)
    m[cbind(cells[[k]]$row, cells[[k]]$col)] <- cells[[k]]$value
    if (!is.null(col_totals)) {
      # Every column group has records, so its totals are complete.
      m <- rbind(m, col_totals[[k]]$value)
    }
    out <- lapply(seq_len(col$n), function(j) m[, j])
    if (!is.null(row_totals)) {
      total <- c(row_totals[[k]]$value, if (!is.null(col_totals)) grand[[k]]$value)
      out <- c(out, list(total))
    }
    out
  }
  blocks <- lapply(seq_along(cells), block)

  names <- c(labels, if (!is.null(row_totals)) "Totals")
  if (length(variables) > 1) {
    names <- unlist(lapply(variables, function(v) {
      if (length(names)) paste(v, names, sep = " | ") else v
    }))
  } else if (length(cols) == 0) {
    names <- ".value"
  }

  by_row <- as.list(safe_pivot_group_values(columns, rows, row))
  if (!is.null(col_totals)) {
    by_row <- lapply(by_row, function(x) x[c(seq_len(row$n), NA)])
    by_row[[1]] <- safe_pivot_add_label(by_row[[1]], "Totals", columns[[rows[[1]]]]$is_number)
  }

  n_row <- row$n + !is.null(col_totals)
  data <- safe_pivot_data_frame(
    c(by_row, unlist(blocks, recursive = FALSE)), make.unique(c(rows, names)), n_row
  )

  width <- length(blocks[[1]])
  start <- length(rows) + (seq_along(blocks) - 1) * width
  layout <- list(
    row_cols = seq_along(rows),
    blocks = lapply(start, function(s) s + seq_len(col$n)),
    total_cols = if (!is.null(row_totals)) start + width else integer(),
    total_row = if (!is.null(col_totals)) n_row else integer()
  )
  list(data = data, layout = layout)
}

# Put `label` in the last place of a row variable.
safe_pivot_add_label <- function(x, label, is_number) {
  if (is.factor(x)) {
    levels(x) <- union(levels(x), label)
  } else {
    x <- if (is_number) safe_pivot_number_text(as.numeric(x)) else as.character(x)
  }
  x[length(x)] <- label
  x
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
#' Rows, columns, values, aggregator, filters and sort order are read from `config`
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
    respect_factor_order = TRUE,
    totals = FALSE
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

  # Orders other than by name come from the sort arrows of the widget.
  order_of <- function(x) {
    x <- unlist(x)
    if (length(x) == 1 && x %in% c("value_a_to_z", "value_z_to_a")) x else "key_a_to_z"
  }

  res <- safe_pivot_build(
    data[keep, , drop = FALSE],
    rows = config$rows,
    cols = config$cols,
    vals = config$vals,
    aggregator = aggregator,
    missing_label = missing_label,
    show_missing_category = show_missing_category,
    respect_factor_order = respect_factor_order,
    totals = totals,
    row_order = order_of(config$rowOrder),
    col_order = order_of(config$colOrder)
  )

  res$config$inclusions <- inclusions
  res$config$exclusions <- exclusions
  res$config$renderer <- unlist(config$rendererName)
  res
}
