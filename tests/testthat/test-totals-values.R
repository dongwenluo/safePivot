# Totals and several value variables. That the totals equal those on screen is
# tested for every aggregator in test-browser-parity.R.

test_that("totals are computed from the records, not from the cells", {
  res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean", totals = TRUE)

  expect_equal(names(res$wide), c("cyl", "3", "4", "5", "Totals"))
  expect_equal(res$wide$cyl, c("4", "6", "8", "Totals"))
  expect_equal(res$wide$Totals, c(unname(tapply(mtcars$mpg, mtcars$cyl, mean)), mean(mtcars$mpg)))
  expect_equal(unlist(res$wide[4, 2:4], use.names = FALSE), as.vector(tapply(mtcars$mpg, mtcars$gear, mean)))
  expect_equal(res$totals$row, data.frame(cyl = c(4, 6, 8), .value = res$wide$Totals[1:3]))
  expect_equal(res$totals$grand$.value, mean(mtcars$mpg))
  # long holds cells only.
  expect_equal(res$long, safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean")$long)
})

test_that("totals can be asked for one side, and suit any layout", {
  f <- function(...) safe_pivot_compute(iris, vals = "Sepal.Length", aggregator = "Sum", ...)$wide
  iris$size <- ifelse(iris$Petal.Length > 4, "big", "small")

  expect_equal(names(f(rows = "Species", cols = "size", totals = "row")), c("Species", "big", "small", "Totals"))
  expect_equal(nrow(f(rows = "Species", cols = "size", totals = "row")), 3)
  expect_equal(nrow(f(rows = "Species", cols = "size", totals = "col")), 4)
  # Without column variables the values are the row totals already.
  expect_equal(names(f(rows = "Species", totals = TRUE)), c("Species", ".value"))
  expect_equal(f(rows = "Species", totals = TRUE)$.value[4], sum(iris$Sepal.Length))
  expect_equal(names(f(cols = "size", totals = TRUE)), c("big", "small", "Totals"))
  expect_equal(nrow(f(cols = "size", totals = TRUE)), 1)
  expect_equal(f(totals = TRUE)$.value, sum(iris$Sepal.Length))
  # A factor stays a factor.
  expect_equal(levels(f(rows = "Species", totals = TRUE)$Species), c(levels(iris$Species), "Totals"))
  expect_error(f(totals = "all"), "`totals` must be")
  expect_error(f(totals = NA), "`totals` must be")
})

test_that("several value variables give one block each", {
  one <- lapply(c("mpg", "hp"), function(v) {
    safe_pivot_compute(mtcars, "cyl", "gear", v, "Median", totals = TRUE)
  })
  both <- safe_pivot_compute(mtcars, "cyl", "gear", c("mpg", "hp"), "Median", totals = TRUE)

  expect_equal(both$wide[2:5], one[[1]]$wide[-1], ignore_attr = "names")
  expect_equal(both$wide[6:9], one[[2]]$wide[-1], ignore_attr = "names")
  expect_equal(names(both$wide)[c(2, 5, 6)], c("mpg | 3", "mpg | Totals", "hp | 3"))
  expect_equal(names(both$long), c("cyl", "gear", ".variable", ".value"))
  expect_equal(both$long[both$long$.variable == "hp", ".value"], one[[2]]$long$.value)
  expect_equal(both$totals$grand$.variable, c("mpg", "hp"))
  expect_equal(both$layout$blocks, list(2:4, 6:8))

  expect_equal(names(safe_pivot_compute(mtcars, "cyl", NULL, c("mpg", "hp"), "Mean")$wide), c("cyl", "mpg", "hp"))
  # Count needs no value: one table, as before.
  expect_equal(names(safe_pivot_compute(mtcars, "cyl", NULL, c("mpg", "hp"), "Count")$wide), c("cyl", ".value"))
  # A single value keeps its shape.
  expect_equal(names(one[[1]]$long), c("cyl", "gear", ".value"))
})

test_that("the widget says that it shows one value variable", {
  expect_message(w <- safePivot(mtcars, "cyl", vals = c("mpg", "hp")), "one value variable at a time: `mpg`")
  expect_equal(w$x$vals, "mpg")
})

test_that("tables without records keep their shape", {
  none <- iris[0, ]
  expect_equal(safe_pivot_compute(none, aggregator = "Count")$wide$.value, 0)
  for (totals in c(FALSE, TRUE)) {
    res <- safe_pivot_compute(none, "Species", NULL, "Sepal.Length", "Mean", totals = totals)
    expect_equal(nrow(res$long), 0)
    expect_equal(nrow(res$wide), as.integer(totals))
    expect_no_error(safe_pivot_compute(none, "Species", "Petal.Width", "Sepal.Length", "Mean", totals = totals))
  }
})
