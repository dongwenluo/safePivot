test_that("a result says what it is", {
  res <- safe_pivot_compute_from_config(
    mtcars,
    list(rows = "cyl", cols = "gear", vals = "mpg", aggregatorName = "Mean",
         exclusions = list(carb = as.list(1:7), am = list("1"))),
    totals = TRUE
  )
  out <- capture.output(expect_invisible(print(res)))
  expect_equal(out[1:3], c("<safe_pivot> Mean of mpg", "rows:    cyl", "columns: gear"))
  expect_true("without: carb = 1, 2, 3, 4, 5 and 2 more" %in% out)
  expect_true("without: am = 1" %in% out)
  expect_match(out, "Totals", all = FALSE)

  long <- safe_pivot_compute(data.frame(k = 1:30), "k", aggregator = "Count")
  expect_match(capture.output(print(long, n = 3)), "and 27 more rows", all = FALSE)
  expect_equal(capture.output(print(long))[[1]], "<safe_pivot> Count")
  # Results saved by 0.2.0 still print, as lists.
  expect_output(print(unclass(long)))
})

test_that("every aggregator is described on the help page", {
  table <- strsplit(safe_pivot_aggregator_table(), "\n")[[1]]
  reg <- safe_pivot_aggregator_registry()
  expect_equal(sum(startsWith(table, "| `\"")), nrow(reg))
  expect_no_match(table, "NA|NULL")
  expect_false(anyDuplicated(sub(".*` \\| ", "", table[-(1:4)])) > 0)
})
