# Files written by the export helpers, read back.

xlsx <- function(...) {
  file <- withr_file(".xlsx")
  safe_pivot_write_xlsx(..., file = file)
  openxlsx::loadWorkbook(file)
}
withr_file <- function(ext) tempfile("safePivot-", fileext = ext)

# Style of one cell (row and column of the sheet) as a small list.
cell_style <- function(wb, i, j) {
  hit <- Filter(function(s) any(s$rows == i & s$cols == j), wb$styleObjects)
  if (length(hit) == 0) return(list())
  st <- hit[[length(hit)]]$style
  list(fill = sub("^FF", "#", unlist(st$fill$fillFg)[[1]] %||% NA_character_),
       bold = "BOLD" %in% st$fontDecoration,
       format = st$numFmt$formatCode %||% unlist(st$numFmt)[["numFmtId"]])
}

d <- data.frame(g = c("a", "a", "b", "b", "c"), h = c("u", "v", "u", "v", "u"), y = c(0, 1, 5, 10, NA))

test_that("Excel keeps the values and shows them as on screen", {
  skip_if_not_installed("openxlsx")
  file <- withr_file(".xlsx")
  res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean")
  safe_pivot_write_xlsx(res, file)
  back <- openxlsx::read.xlsx(file)
  expect_equal(back, res$wide, ignore_attr = TRUE)

  expect_equal(cell_style(xlsx(res), 2, 2)$format, "0.000")
  expect_equal(cell_style(xlsx(res, numeric_digits = 0), 2, 2)$format, "0")
  pct <- safe_pivot_compute(d, "g", "h", "y", "Missing % within Cell")
  expect_match(cell_style(xlsx(pct), 2, 2)$format, "0.0(\"|&quot;)%(\"|&quot;)")
  n <- safe_pivot_compute(d, "g", "h", "y", "N missing")
  expect_equal(cell_style(xlsx(n), 2, 2)$format, "0")
})

test_that("zero, empty, high and low cells are marked", {
  skip_if_not_installed("openxlsx")
  res <- safe_pivot_compute(d, "g", "h", "y", "Sum")
  wb <- xlsx(res, include_heatmap = FALSE)
  expect_equal(cell_style(wb, 2, 2)$fill, "#FEF3C7") # 0
  expect_equal(cell_style(wb, 2, 3)$fill, "#EFF6FF") # 1, low
  expect_equal(cell_style(wb, 3, 3)$fill, "#FFF7ED") # 10, high
  expect_equal(cell_style(wb, 4, 2)$fill, "#E5E7EB") # only a missing value
  expect_equal(cell_style(wb, 4, 3)$fill, "#E5E7EB") # no record
  # A small number is not zero.
  d$y[1] <- 1e-9
  wb <- xlsx(safe_pivot_compute(d, "g", "h", "y", "Sum"), include_heatmap = FALSE,
             conditional_format_mode = "data_quality")
  expect_equal(cell_style(wb, 2, 2)$fill %||% NA_character_, NA_character_)
})

test_that("the renderer on screen decides what is coloured", {
  skip_if_not_installed("openxlsx")
  with <- function(renderer, ...) {
    xlsx(safe_pivot_compute_from_config(
      d, list(rows = "g", cols = "h", vals = "y", aggregatorName = "Sum", rendererName = renderer)
    ), heatmap_palette = "green", ...)
  }
  top <- toupper(safe_pivot_palettes$green[[3]])
  bottom <- toupper(safe_pivot_palettes$green[[1]])

  expect_equal(cell_style(with("Heatmap"), 3, 3)$fill, top)
  expect_equal(cell_style(with("Heatmap"), 2, 2)$fill, bottom)
  expect_equal(cell_style(with("Row Heatmap"), 2, 3)$fill, top)
  expect_equal(cell_style(with("Col Heatmap"), 3, 2)$fill, top)
  expect_equal(cell_style(with("Heatmap", heatmap_scope = "row"), 2, 3)$fill, top)
  expect_equal(cell_style(with("Table"), 2, 2)$fill, "#FEF3C7")
  expect_equal(cell_style(with("Bar Chart"), 2, 2)$fill, "#FEF3C7")
})

test_that("totals are bold and do not disturb the scale of the cells", {
  skip_if_not_installed("openxlsx")
  res <- safe_pivot_compute(d, "g", "h", "y", "Sum", totals = TRUE)
  wb <- xlsx(res, include_heatmap = FALSE)
  expect_equal(cell_style(wb, 5, 1)[c("fill", "bold")], list(fill = "#EEF2F7", bold = TRUE))
  expect_equal(cell_style(wb, 5, 4)[c("fill", "bold")], list(fill = "#EEF2F7", bold = TRUE))
  expect_equal(cell_style(wb, 3, 3)$fill, "#FFF7ED")
  wb <- xlsx(res, include_heatmap = TRUE, include_conditional_format = FALSE, heatmap_palette = "green")
  expect_equal(cell_style(wb, 3, 3)$fill, toupper(safe_pivot_palettes$green[[3]]))
  expect_equal(cell_style(wb, 3, 4)$fill, toupper(safe_pivot_palettes$green[[3]]))
})

test_that("each value variable has its own scale", {
  skip_if_not_installed("openxlsx")
  d$z <- 1000 * d$y
  res <- safe_pivot_compute(d, "g", "h", c("y", "z"), "Sum")
  wb <- xlsx(res, include_heatmap = TRUE, include_conditional_format = FALSE)
  expect_equal(cell_style(wb, 3, 3)$fill, cell_style(wb, 3, 5)$fill)
})

test_that("text, dates, plain data frames and old results are written", {
  skip_if_not_installed("openxlsx")
  text <- safe_pivot_compute(data.frame(g = "a", y = "5"), "g", NULL, "y", "List unique values")
  expect_equal(cell_style(xlsx(text), 2, 2)$fill %||% NA_character_, NA_character_) # looks like a number, but is text

  file <- withr_file(".xlsx")
  day <- data.frame(day = as.Date("2026-01-01") + 0:1, n = 1:2)
  safe_pivot_write_xlsx(day, file)
  expect_equal(openxlsx::read.xlsx(file, detectDates = TRUE), day)

  old <- unclass(safe_pivot_compute(d, "g", "h", "y", "Sum"))[c("long", "wide", "config")]
  expect_equal(cell_style(xlsx(old), 2, 2)$fill, "#FEF3C7")
})

test_that("the options are checked", {
  skip_if_not_installed("openxlsx")
  res <- safe_pivot_compute(d, "g", "h", "y", "Sum")
  f <- function(...) safe_pivot_write_xlsx(res, withr_file(".xlsx"), ...)
  expect_error(f(heatmap_palette = "pink"), "Unsupported heatmap_palette")
  expect_error(f(conditional_format_mode = "all"), "Unsupported conditional_format_mode")
  expect_error(f(heatmap_scope = "cell"), "Unsupported heatmap_scope")
  expect_error(f(high_threshold = 0.1, low_threshold = 0.2), "must be smaller")
  expect_error(f(numeric_digits = -1), "whole number")
  expect_error(safe_pivot_write_xlsx(1, withr_file(".xlsx")), "must be a data frame or a result")
  expect_error(safe_pivot_write_xlsx(d[0, ], withr_file(".xlsx")), "empty pivot table")
})

test_that("CSV holds the wide or the long table", {
  res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean")
  for (which in c("wide", "long")) {
    file <- withr_file(".csv")
    safe_pivot_write_csv(res, file, which)
    expect_equal(utils::read.csv(file, check.names = FALSE), res[[which]])
  }
})

test_that("export helpers write CSV, RDS, RData, and Excel files", {
  res <- safe_pivot_compute(
    iris,
    rows = "Species",
    vals = "Sepal.Length",
    aggregator = "Median"
  )

  csv_file <- tempfile(fileext = ".csv")
  rds_file <- tempfile(fileext = ".rds")
  rdata_file <- tempfile(fileext = ".RData")
  xlsx_file <- tempfile(fileext = ".xlsx")

  safe_pivot_write_csv(res, csv_file, which = "wide")
  expect_true(file.exists(csv_file))
  expect_gt(file.info(csv_file)$size, 0)

  csv_read <- utils::read.csv(csv_file, check.names = FALSE)
  expect_true("Species" %in% names(csv_read))

  safe_pivot_write_rds(res, rds_file)
  expect_true(file.exists(rds_file))
  expect_gt(file.info(rds_file)$size, 0)

  rds_read <- readRDS(rds_file)
  expect_safe_pivot_result(rds_read)

  safe_pivot_write_rdata(
    res,
    rdata_file,
    object_name = "safePivot_result"
  )
  expect_true(file.exists(rdata_file))
  expect_gt(file.info(rdata_file)$size, 0)

  env <- new.env(parent = emptyenv())
  load(rdata_file, envir = env)
  expect_true(exists("safePivot_result", envir = env))
  expect_safe_pivot_result(get("safePivot_result", envir = env))

  skip_if_not_installed("openxlsx")

  safe_pivot_write_xlsx(res, xlsx_file)
  expect_true(file.exists(xlsx_file))
  expect_gt(file.info(xlsx_file)$size, 0)
})

test_that("export helpers validate export options", {
  res <- safe_pivot_compute(
    iris,
    rows = "Species",
    vals = "Sepal.Length",
    aggregator = "Median"
  )

  csv_file <- tempfile(fileext = ".csv")

  expect_error(
    safe_pivot_write_csv(res, csv_file, which = "bad"),
    "which|wide|long"
  )
})
