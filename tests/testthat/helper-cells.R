# Cells of a wide table, and small data sets with known answers.


expect_safe_pivot_result <- function(res) {
  expect_true(is.list(res))
  expect_true(all(c("long", "wide", "config") %in% names(res)))
  expect_s3_class(res$long, "data.frame")
  expect_s3_class(res$wide, "data.frame")
  expect_true(is.list(res$config))
}

get_cell <- function(wide, row_value, col_name, row_col = "grp") {
  expect_true(row_col %in% names(wide))
  expect_true(col_name %in% names(wide))

  out <- wide[[col_name]][wide[[row_col]] == row_value]
  expect_length(out, 1)

  out
}

expect_cell_equal <- function(wide, row_value, col_name, expected, row_col = "grp", tolerance = 1e-8) {
  actual <- get_cell(wide, row_value, col_name, row_col = row_col)
  expect_equal(actual, expected, tolerance = tolerance)
}

expect_cell_na <- function(wide, row_value, col_name, row_col = "grp") {
  actual <- get_cell(wide, row_value, col_name, row_col = row_col)
  expect_true(is.na(actual))
}

expect_value_equal <- function(wide, expected, tolerance = 1e-8) {
  expect_true(".value" %in% names(wide))
  expect_equal(wide$.value, expected, tolerance = tolerance)
}

quality_dat <- function() {
  data.frame(
    row = c("A", "A", "A", "B", "B", "C"),
    col = c("X", "X", "Y", "X", "Y", "X"),
    y = c(0, 1, NA, 0, 5, NA)
  )
}

fraction_dat <- function() {
  data.frame(
    grp = c("A", "A", "B", "B"),
    col = c("X", "Y", "X", "Y"),
    y = c(1, 3, 2, 4)
  )
}
