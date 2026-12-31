# The definitions of R/values.R, and the statistics against base R.

test_that("numbers are written as the browser writes them", {
  expect_equal(
    safe_pivot_number_text(c(100000, 1e-7, 0.1 + 0.2, 1e21, 123456789012, -0.5, 1.5e-10, NA, Inf, 1e-6)),
    c("100000", "1e-7", "0.3", "1e+21", "123456789012", "-0.5", "1.5e-10", NA, "Inf", "0.000001")
  )
})

test_that("text has a natural order, whatever the locale", {
  x <- c("a10", "B", "a2", "10", "b1c10", "2", "a", "b1c9", "-1", "a02")
  expect_equal(x[safe_pivot_natural_order(x)],
               c("-1", "2", "10", "B", "a", "a02", "a2", "a10", "b1c9", "b1c10"))
  expect_equal(safe_pivot_natural_order(character()), integer())
})

test_that("one definition of missing and numeric", {
  col <- safe_pivot_column(c("1", " 2 ", "", NA, "-", "NaN", "x", "(Missing)", "Inf", "1e3"))
  expect_equal(col$missing, c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, FALSE, FALSE))
  expect_equal(col$number, c(1, 2, NA, NA, NA, NA, NA, NA, NA, 1000))

  num <- safe_pivot_column(c(1, NaN, NA, Inf, 0))
  expect_equal(num$missing, c(FALSE, TRUE, TRUE, FALSE, FALSE))
  expect_equal(num$number, c(1, NA, NA, NA, 0))
  expect_equal(safe_pivot_column(factor(c(10, 20)))$number, c(10, 20))
  expect_equal(safe_pivot_column(c(TRUE, NA, FALSE))$number, c(1, NA, 0))
  expect_equal(safe_pivot_column(Sys.Date())$number, NA_real_)
  expect_equal(safe_pivot_column(as.difftime(5, units = "mins"))$number, 5)
})

test_that("the statistics are those of base R", {
  set.seed(3)
  g <- sample(letters[1:8], 500, TRUE)
  g[1:3] <- c("one", "two", "two") # groups with one and two records
  y <- c(rnorm(400, 1e3, 5), rep(NA, 50), rexp(50))[sample(500)]
  base <- list(
    "Sum" = sum, "Mean" = mean, "Median" = stats::median, "Min" = min, "Max" = max,
    "Range" = function(x) diff(range(x)), "Variance" = stats::var, "SD" = stats::sd,
    "SE" = function(x) stats::sd(x) / sqrt(length(x)),
    "CV %" = function(x) 100 * stats::sd(x) / mean(x),
    "Q1" = function(x) stats::quantile(x, 0.25, type = 7, names = FALSE),
    "Q3" = function(x) stats::quantile(x, 0.75, type = 7, names = FALSE),
    "IQR" = stats::IQR
  )
  reg <- safe_pivot_aggregator_registry()
  expect_setequal(names(base), reg$name[reg$family == "stat"])

  for (unit in c(1e-9, 1, 1e9)) {
    x <- y * unit
    x[g == "one"] <- 7 * unit
    ok <- !is.na(x)
    for (agg in names(base)) {
      res <- safe_pivot_compute(data.frame(g, x), "g", vals = "x", aggregator = agg)$wide
      ref <- tapply(x[ok], factor(g[ok], levels = res$g), base[[agg]])
      expect_equal(res$.value / unit, as.vector(ref) / unit, tolerance = 1e-10, info = paste(agg, unit))
    }
  }
})

test_that("many groups and many variables stay exact", {
  set.seed(4)
  d <- as.data.frame(matrix(sample(1000, 6 * 2000, TRUE), 2000))
  res <- safe_pivot_compute(d, rows = names(d), aggregator = "Count")
  expect_equal(nrow(res$long), nrow(unique(d)))
  expect_equal(sum(res$long$.value), 2000)
})

test_that("unusual data frames work or say why not", {
  skip_if_not_installed("data.table")
  dt <- data.table::data.table(g = c("a", "b", "a"), y = 1:3)
  expect_equal(safe_pivot_compute(dt, "g", vals = "y", aggregator = "Sum")$wide, data.frame(g = c("a", "b"), .value = c(4, 2)))
  expect_s3_class(safePivot(dt, "g", vals = "y"), "htmlwidget")
})

test_that("column names are matched exactly first", {
  d <- data.frame(c("a", "b"), 1:2, 3:4)
  names(d) <- c(" g ", "y", " y")
  expect_equal(names(safe_pivot_compute(d, " g ", vals = " y", aggregator = "Sum")$wide), c(" g ", ".value"))
  expect_equal(safe_pivot_compute(d, " g ", vals = " y", aggregator = "Sum")$wide$.value, c(3, 4))
  expect_equal(safe_pivot_compute(d, " g ", vals = "y ", aggregator = "Sum")$wide$.value, c(1, 2))

  names(d) <- c(".value", "y", "y")
  expect_warning(res <- safe_pivot_compute(d, ".value", vals = "y", aggregator = "Sum"), "Duplicated column name")
  expect_equal(res$wide, data.frame(.value = c("a", "b"), .value.1 = c(1, 2)))

  d <- data.frame(g = 1:2)
  d$m <- matrix(1:4, 2)
  expect_error(safePivot(d), "Column 'm' holds a table")
  expect_error(safe_pivot_compute(1:3), "must be a data frame")
})

test_that("dates give one warning and no numbers", {
  d <- data.frame(g = c("a", "a", "b"), d = as.Date("2026-01-01") + 0:2)
  expect_warning(res <- safe_pivot_compute(d, "g", vals = "d", aggregator = "Max"), "Dates are not numbers")
  expect_equal(res$wide$.value, c(NA_real_, NA_real_))
  expect_no_warning(res <- safe_pivot_compute(d, "g", vals = "d", aggregator = "Count unique"))
  expect_equal(res$wide$.value, c(2, 1))
})

test_that("an aggregator must be named", {
  expect_error(safePivot(iris, aggregator = NULL), "Unsupported aggregator: NULL")
  expect_error(safe_pivot_compute(iris, "Species", aggregator = c("Count", "Mean")), "Unsupported aggregator")
})
