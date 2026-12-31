# ============================================================
# filters.R
# Pivot filters: PivotTable.js inclusions and exclusions.
# ============================================================

# A filter list as a named list of texts, written as the browser writes them.
# Accepts lists sent by Shiny and lists written in R.
safe_pivot_clean_filters <- function(x, arg = "filters") {
  x <- safe_pivot_check_named_list(x, arg)
  lapply(x, safe_pivot_filter_text)
}

safe_pivot_filter_text <- function(x) {
  if (is.list(x)) {
    return(as.character(unlist(lapply(x, function(v) if (is.null(v)) "null" else safe_pivot_filter_text(v)))))
  }
  out <- if (safe_pivot_is_number(x)) safe_pivot_number_text(as.numeric(x) + 0) else safe_pivot_text(x)
  out[is.na(x)] <- "null"
  out
}

# Which records do the filters keep? `...` goes to safe_pivot_column(), so
# that the keys are those of the table. Variables not in `data` are ignored.
safe_pivot_filter_rows <- function(data, inclusions, exclusions, ...) {
  keep <- rep(TRUE, nrow(data))

  for (nm in intersect(union(names(inclusions), names(exclusions)), names(data))) {
    col <- safe_pivot_column(data[[nm]], ...)
    is_in <- function(filter) {
      if (col$is_number) {
        # Numbers are compared as numbers, however they are written.
        number <- suppressWarnings(as.numeric(filter))
        code <- match(safe_pivot_digits15(number[!is.na(number)]),
                      safe_pivot_digits15(as.numeric(col$label)))
      } else {
        code <- match(filter, col$label)
      }
      col$code %in% code[!is.na(code)] | (is.na(col$code) & "null" %in% filter)
    }
    if (length(exclusions[[nm]])) keep <- keep & !is_in(exclusions[[nm]])
    if (length(inclusions[[nm]])) keep <- keep & is_in(inclusions[[nm]])
  }

  keep
}
