# The export module: without a browser, then in one.

skip_if_not_installed("shiny")

read_csv <- function(file) utils::read.csv(file, check.names = FALSE)

# A library that holds the package under test, for a second R process.
# devtools::test() only loads the source: then it is installed first.
library_under_test <- function() {
  path <- system.file(package = "safePivot")
  if (file.exists(file.path(path, "Meta", "package.rds"))) {
    return(dirname(path))
  }
  lib <- tempfile("library-")
  dir.create(lib)
  utils::install.packages(
    normalizePath(test_path("..", "..")), lib = lib, repos = NULL, type = "source",
    INSTALL_opts = c("--no-docs", "--no-test-load"), quiet = TRUE
  )
  lib
}

test_that("before the widget reports, the module uses the widget's arguments", {
  shiny::testServer(
    safePivotExportServer,
    args = list(data = iris, rows = "Species", vals = "Sepal.Length", aggregator = "Mean",
                exclusions = list(Species = "setosa"), file_name = "flowers"),
    {
      expect_equal(session$returned()$config$rows, "Species")
      expect_equal(as.character(session$returned()$wide$Species), c("versicolor", "virginica", "Totals"))
      expect_equal(session$returned()$config$renderer, "Table")
      expect_match(output$csv, "flowers[.]csv")
      expect_equal(read_csv(output$csv)$.value, session$returned()$wide$.value)
      expect_equal(readRDS(output$rds)$wide, session$returned()$wide)
    }
  )
})

test_that("the module follows the widget, and starts again with new data", {
  cars <- shiny::reactiveVal(mtcars)
  shiny::testServer(
    safePivotExportServer,
    args = list(data = shiny::reactive(cars()), rows = "cyl", cols = "gear", vals = "mpg",
                aggregator = "Mean", show_col_totals = FALSE),
    {
      expect_equal(names(session$returned()$wide), c("cyl", "3", "4", "5", "Totals"))
      session$setInputs(pivot_config = list(
        rows = list("gear"), cols = list(), vals = list("hp"), aggregatorName = "Sum",
        rendererName = "Heatmap", inclusions = list(), exclusions = list(gear = list("5"))
      ))
      expect_equal(session$returned()$wide,
                   safe_pivot_compute(mtcars[mtcars$gear != 5, ], "gear", NULL, "hp", "Sum")$wide)

      # An aggregator without a value: a message, not a crash.
      session$setInputs(pivot_config = list(rows = list("gear"), aggregatorName = "Mean"))
      expect_error(session$returned(), "Choose a value variable", class = "shiny.silent.error")

      cars(data.frame(cyl = 1:2, gear = 1, mpg = 3:4))
      session$flushReact()
      expect_equal(session$returned()$wide$`1`, c(3, 4))
    }
  )
})

test_that("an error in the data is shown and does not end the session", {
  broken <- shiny::reactiveVal(TRUE)
  suppressWarnings(shiny::testServer(
    safePivotExportServer,
    args = list(data = shiny::reactive(if (broken()) stop("no connection") else mtcars),
                rows = "cyl", vals = c("mpg", "hp"), aggregator = "Mean"),
    {
      session$flushReact()
      expect_error(session$returned(), "no connection")
      broken(FALSE)
      expect_message(session$flushReact(), "one value variable at a time")
      expect_equal(session$returned()$config$vals, "mpg")
    }
  ))
})

test_that("a table filtered down to nothing is empty, not an error", {
  config <- list(rows = "cyl", cols = "gear", vals = "mpg", aggregatorName = "Mean",
                 exclusions = list(cyl = list(4, 6, 8)))
  expect_equal(nrow(safe_pivot_compute_from_config(mtcars, config)$wide), 0)
  wide <- safe_pivot_compute_from_config(mtcars, config, totals = TRUE)$wide
  expect_equal(wide, data.frame(cyl = "Totals", Totals = NA_real_))
})

test_that("the module checks its arguments", {
  expect_error(safePivotExportServer("a", iris, row = "Species"), "named arguments of safePivot")
  expect_error(safePivotExportServer("a", iris, "Species"), "named arguments of safePivot")
  expect_error(safePivotExportUI("a", formats = "pdf"), "Unsupported format")
  html <- as.character(safePivotExportUI("a", formats = c("csv", "rds")))
  expect_match(html, 'id="a-pivot"', fixed = TRUE)
  expect_match(html, 'id="a-csv"', fixed = TRUE)
  expect_no_match(html, 'id="a-xlsx"', fixed = TRUE)
})

test_that("in a real app, the files hold the table on screen", {
  s <- skip_if_no_browser()
  skip_if_not_installed("openxlsx")
  skip_if_not_installed("callr")

  port <- httpuv::randomPort()
  log <- tempfile(fileext = ".log")
  app <- callr::r_bg(
    function(port, lib, paths) {
      .libPaths(paths)
      library(safePivot, lib.loc = lib)
      shiny::runApp(
        shiny::shinyApp(
          shiny::fluidPage(safePivotExportUI("m")),
          function(input, output) {
            safePivotExportServer("m", mtcars, rows = "cyl", cols = "gear", vals = "mpg",
                                  aggregator = "Mean", renderer = "Heatmap")
          }
        ),
        port = port, launch.browser = FALSE
      )
    },
    list(port, library_under_test(), .libPaths()),
    stdout = log, stderr = "2>&1"
  )
  on.exit(app$kill(), add = TRUE)

  url <- paste0("http://127.0.0.1:", port)
  for (i in 1:300) {
    up <- tryCatch({ close(url(url, "rb")); TRUE }, error = function(e) FALSE, warning = function(w) FALSE)
    if (up || !app$is_alive()) break
    Sys.sleep(0.1)
  }
  if (!up) stop("The app did not start:\n", paste(readLines(log), collapse = "\n"))

  loaded <- s$Page$loadEventFired(wait_ = FALSE)
  s$Page$navigate(url, wait_ = FALSE)
  s$wait_for(loaded)
  wait_for <- function(js) {
    for (i in 1:100) {
      if (isTRUE(browser_eval(js))) return(TRUE)
      Sys.sleep(0.1)
    }
    FALSE
  }
  expect_true(wait_for("$('td.pvtVal').length === 9 && !!document.querySelector('#m-csv[href*=download]')"))

  download <- function(format) {
    # Let Shiny handle the last change first.
    browser_settle()
    Sys.sleep(0.5)
    expect_true(wait_for("!$('html').hasClass('shiny-busy')"))
    file <- tempfile(fileext = paste0(".", format))
    href <- browser_eval(sprintf("document.querySelector('#m-%s').href", format))
    utils::download.file(href, file, mode = "wb", quiet = TRUE)
    file
  }
  screen <- function() {
    jsonlite::fromJSON(browser_eval("JSON.stringify($('td.pvtVal').map(function () {
      return this.getAttribute('data-value') === 'null' ? NaN : +this.getAttribute('data-value'); }).get())"))
  }
  cells <- function(csv) as.vector(t(as.matrix(read_csv(csv)[1:sum(read_csv(csv)$cyl != "Totals"), -c(1, 5)])))

  expect_equal(cells(download("csv")), screen(), ignore_attr = TRUE)

  # Change the aggregator, then filter a value out, as a user would.
  browser_eval("$('.pvtAggregator').val('Max').trigger('change'); 1")
  browser_settle()
  browser_eval("(function () {
    var pill = $('.pvtAttr').filter(function () { return $(this).data('attrName') === 'cyl'; });
    pill.find('.pvtTriangle').click();
    var box = $('.pvtFilterBox:visible');
    box.find('.pvtCheckContainer input').first().click();
    box.find('button').filter(function () { return $(this).text() === 'Apply'; }).click();
    return 1;
  })()")
  expect_true(wait_for("$('td.pvtVal').length === 6"))
  file <- download("csv")
  expect_equal(read_csv(file)$cyl, c("6", "8", "Totals"))
  expect_equal(cells(file), screen(), ignore_attr = TRUE)
  expect_equal(max(screen(), na.rm = TRUE), max(mtcars$mpg[mtcars$cyl != 4]))

  sheet <- openxlsx::read.xlsx(download("xlsx"))
  expect_equal(sheet[[1]], c("6", "8", "Totals"))
  expect_equal(as.vector(t(as.matrix(sheet[1:2, 2:4]))), screen(), ignore_attr = TRUE)
})
