# ============================================================
# engine.R
# The computation: group ids -> statistics per cell -> values.
#
# A cell is a row group crossed with a column group. All statistics are
# computed for all cells at once, on vectors sorted or counted by cell.
# ============================================================

# Combine classified columns into one group id per record. Groups are numbered
# in display order; NA comes last. `first` is a record of each group.
safe_pivot_groups <- function(columns, n_records) {
  id <- rep(1, n_records)
  for (col in columns) {
    n_codes <- length(col$label) + 1
    code <- col$code
    code[is.na(code)] <- n_codes
    id <- (id - 1) * n_codes + code
    # Renumber at each step, so that ids stay exact with many variables.
    id <- match(id, sort(unique(id)))
  }
  if (length(columns) == 0) {
    return(list(id = as.integer(id), n = 1L, first = NA_integer_))
  }
  n <- if (n_records) max(id) else 0L
  list(id = as.integer(id), n = as.integer(n), first = match(seq_len(n), id))
}

# Sum of `x` per group, 0 for a group without records.
safe_pivot_group_sum <- function(x, id, n) {
  out <- numeric(n)
  if (length(x)) out[tabulate(id, n) > 0] <- rowsum(x, id)[, 1] # sorted by id
  out
}

# Is `total` only the rounding error of terms that cancel? Relative to the
# size of the terms, so the answer does not depend on the unit.
safe_pivot_is_cancelled <- function(total, size) {
  abs(total) <= 1e-12 * size
}

safe_pivot_pct <- function(num, den) {
  out <- 100 * num / den
  out[is.na(den) | den == 0] <- NA_real_
  out
}

# Values that count for a measure: missing, non_missing, zero, non_zero.
safe_pivot_measure_flag <- function(value, measure) {
  number <- value$number
  switch(
    measure,
    missing = value$missing,
    non_missing = !value$missing,
    zero = !is.na(number) & number == 0,
    non_zero = !is.na(number) & number != 0
  )
}

# Numeric summaries (family "stat") per group, NA for a group without numbers.
safe_pivot_group_stat <- function(name, x, id, n) {
  ok <- !is.na(x)
  x <- x[ok]
  id <- id[ok]
  count <- tabulate(id, n)
  empty <- count == 0

  if (name %in% c("Sum", "Mean", "Variance", "SD", "SE", "CV %")) {
    total <- safe_pivot_group_sum(x, id, n)
    if (name == "Sum") {
      total[empty] <- NA_real_
      return(total)
    }
    # As in base R: a second pass removes the rounding error of the first.
    mean <- total / count
    mean <- mean + safe_pivot_group_sum(x - mean[id], id, n) / count
    mean[empty] <- NA_real_
    if (name == "Mean") {
      return(mean)
    }

    variance <- safe_pivot_group_sum((x - mean[id])^2, id, n) / (count - 1)
    variance[count < 2] <- NA_real_
    return(switch(
      name,
      "Variance" = variance,
      "SD" = sqrt(variance),
      "SE" = sqrt(variance / count),
      "CV %" = {
        size <- safe_pivot_group_sum(abs(x), id, n)
        cv <- 100 * sqrt(variance) / mean
        cv[safe_pivot_is_cancelled(mean * count, size)] <- NA_real_
        cv
      }
    ))
  }

  # Order statistics: quantile type 7, the default of R.
  x <- x[order(id, x, method = "radix")]
  before <- cumsum(count) - count
  quantile <- function(p) {
    last <- pmax(count - 1, 0) # an empty group must not give index 0
    at <- last * p
    low <- floor(at)
    a <- x[before + low + 1]
    b <- x[before + pmin(low + 1, last) + 1]
    out <- a + (at - low) * (b - a)
    out[empty] <- NA_real_
    out
  }
  switch(
    name,
    "Median" = quantile(0.5),
    "Min" = quantile(0),
    "Max" = quantile(1),
    "Range" = quantile(1) - quantile(0),
    "Q1" = quantile(0.25),
    "Q3" = quantile(0.75),
    "IQR" = quantile(0.75) - quantile(0.25)
  )
}

# Texts of each group joined by ", "; `id` is sorted. Groups with one text,
# often most of them, are not pasted.
safe_pivot_paste_by <- function(text, id, n) {
  count <- tabulate(id, n)
  out <- character(n)
  out[count == 1] <- text[count[id] == 1]
  many <- count[id] > 1
  out[count > 1] <- vapply(split(text[many], id[many]), paste, "", collapse = ", ",
                           USE.NAMES = FALSE)
  out
}

# The value of every cell that has records.
#
# `row` and `col` come from safe_pivot_groups(); `value` is a classified column
# (NULL for aggregators that need none); `spec` is a registry row. Returns the
# row and column of each cell, in display order, and its value.
safe_pivot_cells <- function(value, row, col, spec) {
  id <- (as.numeric(row$id) - 1) * col$n + col$id # as.numeric: no integer overflow
  cell <- sort(unique(id))
  id <- match(id, cell)
  # Without any grouping there is one cell, even without records.
  if (length(cell) == 0 && row$n == 1L && col$n == 1L) cell <- 1
  n <- length(cell)
  at_row <- as.integer((cell - 1) %/% col$n + 1)
  at_col <- as.integer((cell - 1) %% col$n + 1)

  # Total of a per-record statistic over the row, column or table of each cell.
  over_scope <- function(per_group) {
    switch(
      spec$scope,
      cell = per_group(id, n),
      row = per_group(row$id, row$n)[at_row],
      col = per_group(col$id, col$n)[at_col],
      total = rep(per_group(rep(1L, length(id)), 1L), n)
    )
  }
  count <- function(flag) function(id, n) tabulate(id[flag], n)
  all_records <- rep(TRUE, length(id))

  out <- switch(
    spec$family,
    count = tabulate(id, n),
    n = tabulate(id[safe_pivot_measure_flag(value, spec$measure)], n),
    percent = {
      of_numbers <- spec$measure %in% c("zero", "non_zero")
      base <- if (of_numbers) !is.na(value$number) else all_records
      pct <- safe_pivot_pct(
        count(safe_pivot_measure_flag(value, spec$measure))(id, n),
        over_scope(count(base))
      )
      # Missing is not zero: no numbers, no percentage.
      pct[count(base)(id, n) == 0] <- NA_real_
      pct
    },
    fraction = if (spec$measure == "count") {
      safe_pivot_pct(count(all_records)(id, n), over_scope(count(all_records)))
    } else {
      ok <- !is.na(value$number)
      x <- value$number[ok]
      total <- over_scope(function(id, n) {
        sum <- safe_pivot_group_sum(x, id[ok], n)
        size <- safe_pivot_group_sum(abs(x), id[ok], n)
        sum[safe_pivot_is_cancelled(sum, size)] <- NA_real_
        sum
      })
      safe_pivot_pct(safe_pivot_group_stat("Sum", value$number, id, n), total)
    },
    stat = safe_pivot_group_stat(spec$name, value$number, id, n),
    {
      # count_unique and list: the distinct pairs of cell and value, sorted.
      ok <- !value$missing
      n_labels <- length(value$label)
      pair <- sort(unique((as.numeric(id[ok]) - 1) * n_labels + value$code[ok]))
      in_cell <- as.integer((pair - 1) %/% n_labels + 1)
      if (spec$family == "count_unique") {
        tabulate(in_cell, n)
      } else {
        safe_pivot_paste_by(value$label[(pair - 1) %% n_labels + 1], in_cell, n)
      }
    }
  )

  list(row = at_row, col = at_col, value = out)
}
