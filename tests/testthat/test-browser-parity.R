# The promise of the package: the R result equals the table on screen.
# Every test here compares the real widget, in a real browser, with R.

skip_if_no_browser()

ordinary <- function(n = 240, seed = 1) {
  set.seed(seed)
  data.frame(
    row = factor(sample(c("low", "mid", "high"), n, TRUE), levels = c("low", "mid", "high")),
    col = sample(c("x", "y", "z"), n, TRUE),
    y = sample(c(NA, 0, 0, round(rnorm(20, 5, 3), 2)), n, TRUE)
  )
}

test_that("all aggregators agree on ordinary data", {
  expect_length(all_aggregators(), 42)
  expect_parity(ordinary(), "row", "col", "y", label = "rows and columns")
  expect_parity(ordinary(), "row", NULL, "y", label = "rows only")
})

test_that("results do not depend on the unit or on the order of the records", {
  d <- ordinary()
  d$y <- d$y * 1e-9
  expect_parity(d, "row", "col", "y", label = "x 1e-9")
  d$y <- d$y * 1e18
  expect_parity(d, "row", "col", "y", label = "x 1e9")
  expect_parity(ordinary()[order(ordinary()$y, decreasing = TRUE), ], "row", "col", "y",
                label = "other order")
})

test_that("a factor holding numbers counts by its labels", {
  d <- data.frame(g = c("a", "a", "a", "b"), y = factor(c(10, 20, 40, 0)))
  expect_parity(d, "g", NULL, "y", label = "factor of numbers")
})

test_that("a cell with only missing values has no percentage, not 0", {
  d <- data.frame(g = c("a", "a", "b", "b"), h = c("u", "v", "u", "v"), y = c(1, NA, 0, 3))
  expect_parity(d, "g", "h", "y", label = "all-missing cell")
})

test_that("Inf is a value, but not a number", {
  d <- data.frame(g = c("a", "a", "a", "b"), y = c(1, Inf, NaN, -Inf))
  expect_parity(d, "g", NULL, "y", label = "Inf as value")
  expect_parity(data.frame(g = c(1, Inf, -Inf, NA, 2), y = 1:5), "g", NULL, "y",
                label = "Inf as group")
})

test_that("dates are not numbers", {
  d <- data.frame(g = c("a", "a", "b"), y = as.Date("2026-01-01") + c(0, 1, NA))
  expect_parity(d, "g", NULL, "y", label = "Date value")
  d$y <- as.POSIXct("2026-01-01 23:30:00", tz = "Pacific/Auckland") + c(0, 3600, NA)
  expect_parity(d, "g", NULL, "y", label = "date-time value")
})

test_that("a grouping variable can be the value, and the missing label is missing", {
  d <- data.frame(g = c("a", NA, "", "b"), h = c("(Missing)", "u", "5", NA))
  expect_parity(d, "g", NULL, "g", label = "value = row variable")
  expect_parity(d, "g", NULL, "h", label = "text equal to missing_label")
})

test_that("small means have a CV; a mean of zero has none", {
  d <- data.frame(g = c("a", "a", "b", "b", "b"), y = c(1e-9, 3e-9, 0.1, 0.2, -0.3))
  expect_parity(d, "g", NULL, "y", label = "small numbers")
})

test_that("rows and columns come in the same order", {
  lev <- c("low", "mid", "high")
  d <- data.frame(a = c("a10", "a2", "a1", "B"), f = factor(c("mid", "high", "low", "mid"), lev),
                  n = c(100000, 0.1 + 0.2, 1e-7, NA), y = 1:4)
  expect_parity(d, "a", "f", "y", "Sum", label = "factor columns")
  expect_parity(d, "f", "a", "y", "Sum", label = "natural order")
  expect_parity(d, "a", "n", "y", "Sum", label = "numbers as columns")
  expect_parity(d, "f", NULL, "a", "List unique values", label = "list order")
})

test_that("column keys and names cannot collide", {
  d <- data.frame(g = "a", h = c("x | y", "x"), k = c("z", "y | z"), y = 1:2)
  expect_parity(d, "g", c("h", "k"), "y", "Sum", label = "separator in the text")
  expect_parity(data.frame(b = "u", h = c("b", "c"), y = 1:2), "b", "h", "y", "Sum",
                label = "row variable named as a level")
  expect_parity(data.frame(all_n = c("u", "v"), y = 1:2), "all_n", NULL, "y",
                label = "column named all_n")
})

test_that("missing categories can stay hidden", {
  one <- data.frame(g = factor(c("a", "a", NA)), y = 1:3)
  expect_parity(one, "g", NULL, "y", show_missing_category = FALSE, label = "one-level factor")
  expect_equal(browser_errors(), character())

  time <- as.POSIXct(c("2026-01-01 23:30:00", "2026-01-02 00:30:00", NA), tz = "Pacific/Auckland")
  expect_parity(data.frame(g = time, y = 1:3), "g", NULL, "y", "Sum",
                show_missing_category = FALSE, label = "date-times")
})

test_that("random messy data agree", {
  mixed <- c(NA, "", " ", "-", "NA", "null", "0", "0.0", "5", " 7 ", "1e3", "abc", "a10", "a9",
             "x | y", "(Missing)", "\u00e9t\u00e9", "Inf", "true", "-3.5")
  for (seed in 1:4) {
    set.seed(seed)
    n <- 150
    d <- data.frame(
      t = sample(mixed, n, TRUE),
      f = factor(sample(mixed[-1], n, TRUE), levels = sample(unique(mixed[-1]))),
      n = sample(c(NA, NaN, Inf, -Inf, 0, 1e5, 1e-7, 0.1 + 0.2, 0.3, -2, 1e21), n, TRUE),
      l = sample(c(TRUE, FALSE, NA), n, TRUE),
      d = sample(c(as.Date("2026-01-01") + 0:3, NA), n, TRUE)
    )
    pick <- sample(names(d), 3)
    show <- seed %% 2 == 0
    lab <- paste("seed", seed, paste(pick, collapse = "/"))
    expect_parity(d, pick[[1]], pick[[2]], pick[[3]], show_missing_category = show, label = lab)
    expect_parity(d, "l", "t", "n", show_missing_category = show, label = paste("seed", seed, "l/t/n"))
    expect_parity(d, "n", "l", "f", show_missing_category = show, label = paste("seed", seed, "n/l/f"))
  }
})

test_that("filters keep the same records", {
  d <- data.frame(
    g = c("a", "b", "c", NA, "a", "b"),
    n = c(100000, 0.1 + 0.2, 1e-7, NA, 5, Inf), l = c(TRUE, FALSE, NA, TRUE, FALSE, TRUE),
    y = 1:6
  )
  filters <- list(
    list(n = 100000), list(n = 0.3), list(n = 1e-7), list(n = "null"), list(n = c(5, Inf)),
    list(l = TRUE), list(l = NA), list(g = "(Missing)"), list(g = "a", n = 0.1 + 0.2)
  )
  for (f in filters) {
    for (kind in c("exclusions", "inclusions")) {
      args <- list(d, rows = "g", vals = "y", aggregator = "Sum")
      args[[kind]] <- f
      lab <- paste(kind, deparse(f))
      shown <- browser_tables(do.call(safePivot, args), "Sum")[[1]]
      res <- safe_pivot_compute_from_config(d, browser_config())
      expect_null(table_difference(shown, res, "g", NULL, "Sum"), label = paste(lab, "(config)"))
      # Before the widget reports back: the same lists as defaults.
      def <- list(d, NULL, default_rows = "g", default_vals = "y", default_aggregator = "Sum")
      def[[paste0("default_", kind)]] <- f
      res <- do.call(safe_pivot_compute_from_config, def)
      expect_null(table_difference(shown, res, "g", NULL, "Sum"), label = paste(lab, "(default)"))
    }
  }
})

test_that("only a true zero is marked as an observed zero", {
  d <- data.frame(g = c("a", "b", "c"), h = "u", y = c(0.00001, 0, 5))
  browser_show(safePivot(d, "g", "h", "y", aggregator = "Sum"))
  Sys.sleep(0.2)
  css <- browser_tables(safePivot(d, "g", "h", "y", aggregator = "Mean"), c("Mean", "Sum"))$Sum$css
  expect_false(grepl("cell-zero", css[1]))
  expect_match(css[2], "cell-zero")
})

test_that("sorting by value on screen also sorts the R result", {
  d <- ordinary()
  d$y[d$row == "mid"] <- NA # an empty total
  d$k <- rep(c("p", "q", "r", "s"), length.out = nrow(d)) # equal totals of Count
  # Not for lists of values: PivotTable.js compares those texts in its own way.
  for (agg in c("Sum", "Median", "Count")) {
    for (clicks in 1:2) {
      w <- safePivot(d, if (agg == "Count") "k" else "row", "col", "y", aggregator = agg)
      browser_show(w)
      for (i in seq_len(clicks)) {
        browser_eval("$('.pvtRowOrder').click(); $('.pvtColOrder').click(); 1")
        Sys.sleep(0.1)
      }
      config <- browser_config()
      expect_equal(config$rowOrder, c("value_a_to_z", "value_z_to_a")[clicks])
      shown <- browser_read(agg)[[1]]
      res <- safe_pivot_compute_from_config(d, config)
      expect_null(table_difference(shown, res, unlist(config$rows), "col", agg), label = paste(agg, clicks))
    }
  }
})
