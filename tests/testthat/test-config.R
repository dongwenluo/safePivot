# safe_pivot_compute_from_config(): the state of the widget, defaults and filters.

test_that("safe_pivot_compute_from_config handles Shiny-style config lists", {
  cfg <- list(
    rows = list("Species"),
    cols = list(),
    vals = list("Sepal.Length"),
    aggregatorName = "Median",
    rendererName = "Table"
  )

  res <- safe_pivot_compute_from_config(
    iris,
    config = cfg,
    default_rows = "Species",
    default_vals = "Sepal.Length",
    default_aggregator = "Median"
  )

  expect_safe_pivot_result(res)
  expect_equal(res$config$rows, "Species")
  expect_equal(res$config$vals, "Sepal.Length")
  expect_equal(res$config$aggregator, "Median")
})

test_that("safe_pivot_compute_from_config uses defaults when config is NULL", {
  res <- safe_pivot_compute_from_config(
    iris,
    config = NULL,
    default_rows = "Species",
    default_vals = "Sepal.Length",
    default_aggregator = "Median"
  )

  expect_safe_pivot_result(res)
  expect_equal(res$config$rows, "Species")
  expect_equal(res$config$vals, "Sepal.Length")
  expect_equal(res$config$aggregator, "Median")
})

test_that("safe_pivot_compute_from_config keeps cleared fields empty", {
  cfg <- list(
    rows = list(),
    cols = list(),
    vals = list("Sepal.Length"),
    aggregatorName = NULL
  )

  res <- safe_pivot_compute_from_config(
    iris,
    config = cfg,
    default_rows = "Species",
    default_cols = "Species",
    default_vals = "Sepal.Width",
    default_aggregator = "Mean"
  )

  expect_safe_pivot_result(res)
  expect_equal(res$config$rows, character())
  expect_equal(res$config$cols, character())
  expect_equal(res$config$vals, "Sepal.Length")
  expect_equal(res$config$aggregator, "Mean")
  expect_equal(nrow(res$long), 1)
  expect_equal(res$long$.value, mean(iris$Sepal.Length))
})

test_that("safe_pivot_compute_from_config applies exclusions from config", {
  cfg <- list(
    rows = list("Species"),
    cols = list(),
    vals = list("Sepal.Length"),
    aggregatorName = "Mean",
    exclusions = list(Species = list("setosa")),
    inclusions = list(Species = list("versicolor", "virginica"))
  )

  res <- safe_pivot_compute_from_config(iris, config = cfg)

  expect_safe_pivot_result(res)
  expect_setequal(as.character(res$long$Species), c("versicolor", "virginica"))
  expect_equal(
    res$long$.value[res$long$Species == "virginica"],
    mean(iris$Sepal.Length[iris$Species == "virginica"])
  )
  expect_equal(res$config$exclusions, list(Species = "setosa"))
})

test_that("safe_pivot_compute_from_config applies filters on unused variables", {
  cfg <- list(
    rows = list(),
    cols = list(),
    vals = list(),
    aggregatorName = "Count",
    exclusions = list(Species = list("setosa", "virginica"))
  )

  res <- safe_pivot_compute_from_config(iris, config = cfg)

  expect_equal(res$long$.value, 50)
})

test_that("safe_pivot_compute_from_config applies inclusions", {
  cfg <- list(
    rows = list("Species"),
    aggregatorName = "Count",
    inclusions = list(Species = list("setosa"))
  )

  res <- safe_pivot_compute_from_config(iris, config = cfg)

  expect_equal(as.character(res$long$Species), "setosa")
})

test_that("safe_pivot_compute_from_config uses default filters only when config is NULL", {
  res <- safe_pivot_compute_from_config(
    iris,
    config = NULL,
    default_rows = "Species",
    default_aggregator = "Count",
    default_exclusions = list(Species = "setosa")
  )

  expect_false("setosa" %in% as.character(res$long$Species))

  res2 <- safe_pivot_compute_from_config(
    iris,
    config = list(rows = list("Species"), aggregatorName = "Count"),
    default_exclusions = list(Species = "setosa")
  )

  expect_true("setosa" %in% as.character(res2$long$Species))
})

test_that("safe_pivot_compute_from_config filters match browser keys for missing values", {
  df <- data.frame(
    grp = c("a", NA, "b", "b"),
    num = c(1, NA, 2, 3),
    flag = c(TRUE, FALSE, NA, TRUE),
    stringsAsFactors = FALSE
  )

  res <- safe_pivot_compute_from_config(
    df,
    config = list(
      aggregatorName = "Count",
      exclusions = list(grp = list("(Missing)"))
    )
  )
  expect_equal(res$long$.value, 3)

  res <- safe_pivot_compute_from_config(
    df,
    config = list(
      aggregatorName = "Count",
      exclusions = list(num = list("null"), flag = list("false"))
    )
  )
  expect_equal(res$long$.value, 3)

  res <- safe_pivot_compute_from_config(
    df,
    config = list(
      aggregatorName = "Count",
      exclusions = list(flag = list("null"), not_a_column = list("x"))
    )
  )
  expect_equal(res$long$.value, 3)
})
