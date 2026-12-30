# ============================================================
# aggregators.R
# The single list of safePivot aggregators.
#
# Both the R computations and the browser widget read this table, so a
# new aggregator only needs a row here, plus its maths in R/engine.R and
# inst/htmlwidgets/lib/safePivot/aggregators.js.
#
# Columns:
#   name         Name shown in the UI and accepted by `aggregator =`.
#   family       How the value is built:
#                  count        number of records
#                  count_unique number of distinct non-missing values
#                  list         distinct non-missing values, comma separated
#                  n            count of `measure` values
#                  percent      `measure` count as a % of a denominator
#                  fraction     cell `measure` (sum or count) as a % of `scope`
#                  stat         a numeric summary (Mean, SD, ...)
#   measure      missing / non_missing / zero / non_zero for n and percent;
#                sum / count for fraction; NA otherwise.
#   scope        Denominator for percent and fraction: cell, row, col, total.
#   needs_value  Whether a value variable must be chosen.
#   format       Display: integer, number, percent (0-100), text.
# ============================================================

safe_pivot_cache <- new.env(parent = emptyenv())

# Built once per session.
safe_pivot_aggregator_registry <- function() {
  if (is.null(safe_pivot_cache$registry)) {
    safe_pivot_cache$registry <- safe_pivot_build_aggregator_registry()
  }

  safe_pivot_cache$registry
}

safe_pivot_build_aggregator_registry <- function() {
  agg <- function(name, family, measure = NA_character_, scope = NA_character_,
                  needs_value = TRUE, format = "number") {
    data.frame(
      name = name,
      family = family,
      measure = measure,
      scope = scope,
      needs_value = needs_value,
      format = format,
      stringsAsFactors = FALSE
    )
  }

  pct <- function(label, measure) {
    rbind(
      agg(paste(label, "% within Cell"), "percent", measure, "cell", format = "percent"),
      agg(paste(label, "% of Row"), "percent", measure, "row", format = "percent"),
      agg(paste(label, "% of Column"), "percent", measure, "col", format = "percent"),
      agg(paste(label, "% of Total"), "percent", measure, "total", format = "percent")
    )
  }

  fraction <- function(label, measure, needs_value) {
    rbind(
      agg(paste(label, "as Fraction of Total"), "fraction", measure, "total", needs_value, "percent"),
      agg(paste(label, "as Fraction of Rows"), "fraction", measure, "row", needs_value, "percent"),
      agg(paste(label, "as Fraction of Columns"), "fraction", measure, "col", needs_value, "percent")
    )
  }

  rbind(
    agg("Count", "count", needs_value = FALSE, format = "integer"),
    agg("Count unique", "count_unique", format = "integer"),
    agg("List unique values", "list", format = "text"),

    agg("N non-missing", "n", "non_missing", format = "integer"),
    agg("N missing", "n", "missing", format = "integer"),
    pct("Non-missing", "non_missing"),
    pct("Missing", "missing"),

    agg("N zero", "n", "zero", format = "integer"),
    agg("N non-zero", "n", "non_zero", format = "integer"),
    pct("Zero", "zero"),
    pct("Non-zero", "non_zero"),

    agg("Mean", "stat"),
    agg("Median", "stat"),
    agg("Sum", "stat"),
    fraction("Sum", "sum", needs_value = TRUE),
    fraction("Count", "count", needs_value = FALSE),
    agg("Min", "stat"),
    agg("Max", "stat"),
    agg("Range", "stat"),
    agg("Variance", "stat"),
    agg("SD", "stat"),
    agg("SE", "stat"),
    agg("CV %", "stat", format = "percent"),
    agg("Q1", "stat"),
    agg("Q3", "stat"),
    agg("IQR", "stat")
  )
}

# Older names still accepted from R code.
safe_pivot_aggregator_aliases <- function() {
  c(
    "Missing %" = "Missing % within Cell",
    "Non-missing %" = "Non-missing % within Cell"
  )
}

safe_pivot_normalize_aggregator <- function(aggregator) {
  aggregator <- as.character(aggregator)[[1]]
  aliases <- safe_pivot_aggregator_aliases()

  if (aggregator %in% names(aliases)) {
    return(unname(aliases[[aggregator]]))
  }

  aggregator
}

# Names accepted by `aggregator =`: every registry name plus the aliases.
safe_pivot_allowed_aggregators <- function() {
  c(safe_pivot_aggregator_registry()$name, names(safe_pivot_aggregator_aliases()))
}

# One registry row as a list, or NULL for an unknown name.
safe_pivot_aggregator_spec <- function(aggregator) {
  aggregator <- safe_pivot_normalize_aggregator(aggregator)
  reg <- safe_pivot_aggregator_registry()
  i <- match(aggregator, reg$name)

  if (is.na(i)) {
    return(NULL)
  }

  as.list(reg[i, , drop = FALSE])
}

safe_pivot_requires_value <- function(aggregator) {
  spec <- safe_pivot_aggregator_spec(aggregator)
  is.null(spec) || isTRUE(spec$needs_value)
}

# Registry rows sent to the browser widget.
safe_pivot_aggregator_info_for_js <- function() {
  reg <- safe_pivot_aggregator_registry()
  lapply(seq_len(nrow(reg)), function(i) {
    row <- as.list(reg[i, , drop = FALSE])
    row[is.na(row)] <- list(NULL)
    row
  })
}



# ------------------------------------------------------------
# Help page, built from the table above
# ------------------------------------------------------------

# What the browser and R compute, in words.
safe_pivot_describe_aggregator <- function(spec) {
  what <- c(missing = "missing values", non_missing = "non-missing values",
            zero = "values equal to 0", non_zero = "numbers other than 0")
  of <- c(cell = "of the cell", row = "of the row", col = "of the column", total = "of the table")
  stat <- c(
    "Mean" = "Mean", "Median" = "Median", "Sum" = "Sum", "Min" = "Smallest number",
    "Max" = "Largest number", "Range" = "Largest minus smallest number",
    "Variance" = "Variance (divided by n - 1)", "SD" = "Standard deviation",
    "SE" = "Standard error of the mean: SD / sqrt(n)",
    "CV %" = "Coefficient of variation: 100 * SD / mean; empty when the mean is 0",
    "Q1" = "First quartile (`quantile()` type 7)", "Q3" = "Third quartile (`quantile()` type 7)",
    "IQR" = "Q3 - Q1"
  )
  switch(
    spec$family,
    count = "Number of records",
    count_unique = "Number of different non-missing values",
    list = "The different non-missing values, in order",
    n = paste("Number of", what[[spec$measure]]),
    percent = paste0(
      "Number of ", what[[spec$measure]], " in the cell, as % of the ",
      if (spec$measure %in% c("zero", "non_zero")) "numbers " else "records ", of[[spec$scope]]
    ),
    fraction = paste0(
      if (spec$measure == "sum") "Sum of the cell as % of the sum " else "Records of the cell as % of the records ",
      of[[spec$scope]]
    ),
    stat = stat[[spec$name]]
  )
}

# Roxygen lines of the table in ?`safePivot-aggregators`.
safe_pivot_aggregator_table <- function() {
  reg <- safe_pivot_aggregator_registry()
  text <- vapply(seq_len(nrow(reg)), function(i) safe_pivot_describe_aggregator(as.list(reg[i, ])), "")
  paste(c(
    "@section List:", "", "| Aggregator | Value of a cell |", "|---|---|",
    paste0("| `\"", reg$name, "\"` | ", text, " |")
  ), collapse = "\n")
}

#' Aggregators
#'
#' The values that `aggregator` accepts in [safePivot()] and
#' [safe_pivot_compute()], and the choices in the widget. The browser and R
#' read the same list.
#'
#' @eval safe_pivot_aggregator_table()
#'
#' @section Rules:
#' * Percentages and fractions run from 0 to 100 in R results.
#' * A cell without numbers has no summary, no percentage of zeros and no
#'   fraction of a sum: it is empty (`NA`), never 0. Counts can be 0.
#' * Variance, SD, SE and CV % need two numbers or more.
#' * `"Missing %"` and `"Non-missing %"` are older names of the percentages
#'   within a cell and are still accepted.
#'
#' What counts as missing, a number and zero is defined in
#' [safe_pivot_compute()].
#'
#' @name safePivot-aggregators
#' @keywords documentation
NULL
