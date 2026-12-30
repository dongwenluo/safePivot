#' Print a pivot result
#'
#' Shows what was computed, the filters that were applied, and the wide table.
#'
#' @param x A result of [safe_pivot_compute()].
#' @param n Number of rows to show.
#' @param ... Passed on to `print()` for data frames.
#'
#' @return Invisibly returns `x`.
#'
#' @examples
#' print(safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean", totals = TRUE), digits = 3)
#'
#' @export
print.safe_pivot <- function(x, n = 20, ...) {
  config <- x$config
  list_of <- function(v) paste(v, collapse = ", ")
  spec <- safe_pivot_aggregator_spec(config$aggregator)

  cat("<safe_pivot> ", config$aggregator,
      if (isTRUE(spec$needs_value)) paste(" of", list_of(config$vals)), "\n", sep = "")
  if (length(config$rows)) cat("rows:    ", list_of(config$rows), "\n", sep = "")
  if (length(config$cols)) cat("columns: ", list_of(config$cols), "\n", sep = "")
  for (kind in c("inclusions", "exclusions")) {
    for (nm in names(config[[kind]])) {
      values <- config[[kind]][[nm]]
      more <- if (length(values) > 5) paste(" and", length(values) - 5, "more")
      cat(if (kind == "inclusions") "only:    " else "without: ", nm, " = ",
          list_of(utils::head(values, 5)), more, "\n", sep = "")
    }
  }
  cat("\n")

  wide <- x$wide
  print(utils::head(wide, n), row.names = FALSE, ...)
  if (nrow(wide) > n) cat("... and", nrow(wide) - n, "more rows\n")
  invisible(x)
}
