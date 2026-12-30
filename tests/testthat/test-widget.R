# safePivot(): what is sent to the browser, and the aggregator table.

test_that("safePivot rejects unsupported renderers", {
  expect_error(
    safePivot(
      iris,
      rows = "Species",
      vals = "Sepal.Length",
      aggregator = "Mean",
      renderer = "Bad Renderer"
    ),
    "Unsupported renderer"
  )
})

test_that("safePivot carries renderer, heatmap, and Plotly options to the widget", {
  w_heatmap <- safePivot(
    iris,
    rows = "Species",
    vals = "Sepal.Length",
    aggregator = "Median",
    renderer = "Heatmap",
    heatmap_palette = "green"
  )

  expect_s3_class(w_heatmap, "htmlwidget")
  expect_equal(w_heatmap$x$renderer, "Heatmap")
  expect_equal(w_heatmap$x$heatmap_palette, "green")

  w_plot <- safePivot(
    iris,
    rows = "Species",
    vals = "Sepal.Length",
    aggregator = "Median",
    renderer = "Bar Chart",
    plot_default_height = 700,
    plot_max_width = 1000,
    plotly_config = list(displayModeBar = TRUE)
  )

  expect_equal(w_plot$x$renderer, "Bar Chart")
  expect_equal(w_plot$x$plot_default_height, 700)
  expect_equal(w_plot$x$plot_max_width, 1000)
  expect_true(is.list(w_plot$x$plotly_config))
})

test_that("aggregator registry is complete and consistent", {
  reg <- safe_pivot_aggregator_registry()

  expect_false(anyDuplicated(reg$name) > 0)
  expect_true(all(reg$family %in% c(
    "count", "count_unique", "list", "n", "percent", "fraction", "stat"
  )))
  expect_true(all(reg$format %in% c("integer", "number", "percent", "text")))
  expect_true(all(!is.na(reg$measure[reg$family %in% c("n", "percent", "fraction")])))
  expect_true(all(!is.na(reg$scope[reg$family %in% c("percent", "fraction")])))

  # Every registry entry (and alias) is accepted by safe_pivot_compute().
  for (agg in safe_pivot_allowed_aggregators()) {
    expect_no_error(
      safe_pivot_compute(iris, rows = "Species", vals = "Sepal.Length", aggregator = agg)
    )
  }

  expect_equal(safe_pivot_normalize_aggregator("Missing %"), "Missing % within Cell")
  expect_false(safe_pivot_requires_value("Count as Fraction of Rows"))
  expect_true(safe_pivot_requires_value("Sum as Fraction of Rows"))
})

test_that("safePivot sends the aggregator list without aliases", {
  w <- safePivot(iris)
  names_sent <- vapply(w$x$aggregator_info, `[[`, character(1), "name")

  expect_equal(names_sent, safe_pivot_aggregator_registry()$name)
  expect_false("Missing %" %in% names_sent)
})

test_that("safePivot chooses where unused variables go", {
  expect_false(safePivot(iris)$x$unused_attrs_vertical)
  expect_true(safePivot(iris, unused_layout = "left")$x$unused_attrs_vertical)

  wide <- as.data.frame(matrix(1, 2, 20, dimnames = list(NULL, paste0("variable_", 1:20))))
  expect_true(safePivot(wide)$x$unused_attrs_vertical)
  expect_false(safePivot(wide, unused_layout = "top")$x$unused_attrs_vertical)
  expect_error(safePivot(iris, unused_layout = "bottom"))
})

test_that("safePivot badges use the original column types", {
  df <- data.frame(
    d = as.Date("2024-01-01") + 0:2,
    g = c("a", NA, "b"),
    stringsAsFactors = FALSE
  )

  w <- safePivot(df)

  expect_equal(w$x$variable_types$d$type, "date")
  expect_equal(w$x$variable_types$g$type, "chr")
})

test_that("safePivot passes starting filters to the widget", {
  w <- safePivot(
    iris,
    rows = "Species",
    aggregator = "Count",
    exclusions = list(Species = "setosa"),
    inclusions = list(Species = c("versicolor", "virginica"))
  )

  expect_equal(w$x$exclusions, list(Species = list("setosa")))
  expect_equal(w$x$inclusions, list(Species = list("versicolor", "virginica")))

  json <- htmlwidgets:::toJSON(w$x)
  expect_match(json, '"exclusions":{"Species":["setosa"]}', fixed = TRUE)

  expect_error(
    safePivot(iris, exclusions = list(not_a_column = "x")),
    "exclusions` contains unknown"
  )
  expect_error(safePivot(iris, exclusions = list("setosa")), "named list")
})

test_that("the removed pie chart points to its replacement", {
  expect_error(safePivot(mtcars, renderer = "Multiple Pie Chart"), "removed.*Stacked Bar Chart")
  expect_false(any(grepl("Pie", safePivot(mtcars)$x$allowed_renderers)))
})
