# What the widget draws besides the values: charts, filters, layout.

skip_if_no_browser()

chart_info <- function(widget) {
  browser_show(widget)
  Sys.sleep(0.2)
  browser_eval("(function () {
    var p = document.querySelector('.js-plotly-plot');
    if (!p) return null;
    var f = p._fullLayout, t = function (a) { return a && a.title ? a.title.text : null; };
    return {title: f.title.text, x: t(f.xaxis), y: t(f.yaxis), n: p.data.length,
            type: f.xaxis ? f.xaxis.type : null, width: f.width,
            buttons: $(p).find('.modebar-btn').map(function () {
              return this.getAttribute('data-title') || $(this).attr('aria-label'); }).get()};
  })()")
}

cars <- transform(mtcars, gear = factor(gear, levels = c(5, 3, 4)))

test_that("every chart draws, and its axes name what they show", {
  y_is <- c("Bar Chart" = "Mean(mpg)", "Stacked Bar Chart" = "Mean(mpg)", "Line Chart" = "Mean(mpg)",
            "Area Chart" = "Mean(mpg)", "Scatter Chart" = "cyl",
            "Horizontal Bar Chart" = "cyl", "Horizontal Stacked Bar Chart" = "cyl")
  expect_setequal(names(y_is), safe_pivot_chart_renderers)
  for (r in names(y_is)) {
    info <- chart_info(safePivot(cars, "cyl", "gear", "mpg", "Mean", renderer = r))
    expect_equal(info$title, "Mean(mpg) vs gear by cyl", info = r)
    expect_equal(info$y, y_is[[r]], info = r)
    expect_equal(info$n, if (r == "Scatter Chart") 1 else 3, info = r)
    expect_false(any(grepl("cloud", unlist(info$buttons), ignore.case = TRUE)), info = r)
    expect_equal(browser_errors(), character(), info = r)
  }
})

test_that("factor levels get a category axis, numbers a continuous one", {
  expect_equal(chart_info(safePivot(cars, "cyl", "gear", "mpg", "Mean", "Bar Chart"))$type, "category")
  expect_equal(chart_info(safePivot(mtcars, "cyl", "gear", "mpg", "Mean", "Bar Chart"))$type, "linear")
})

test_that("the user's titles win and survive a resize", {
  w <- safePivot(cars, "cyl", "gear", "mpg", "Mean", "Bar Chart",
                 plotly_layout = list(title = "My title", yaxis = list(title = "Miles")))
  expect_equal(chart_info(w)[c("title", "x", "y")], list(title = "My title", x = "gear", y = "Miles"))

  # The chart follows after a short delay.
  browser_eval("(async function () {
    var chart = document.querySelector('.js-plotly-plot'), before = chart._fullLayout.width;
    document.querySelector('.html-widget').style.width = '800px';
    for (var n = 0; n < 500 && chart._fullLayout.width === before; n++)
      await new Promise(function (ok) { setTimeout(ok, 10); });
    return true;
  })()", await = TRUE)
  after <- browser_eval("(function () { var f = document.querySelector('.js-plotly-plot')._fullLayout;
                          return {title: f.title.text, y: f.yaxis.title.text, width: f.width}; })()")
  expect_equal(after$title, "My title")
  expect_equal(after$y, "Miles")
  expect_lt(after$width, 800)
  expect_equal(browser_errors(), character())
})

test_that("a heatmap uses the palette sent by R", {
  browser_show(safePivot(cars, "cyl", "gear", "mpg", "Mean", "Heatmap", heatmap_palette = "green"))
  colours <- browser_eval("$('td.pvtVal').map(function () { return this.style.backgroundColor; }).get()")
  high <- paste0("rgb(", paste(grDevices::col2rgb(safePivot(cars)$x$heatmap_colours[[3]]), collapse = ", "), ")")
  expect_true(high %in% unlist(colours))
})

test_that("the colours of the Excel export are those of the screen", {
  for (r in c("Heatmap", "Row Heatmap", "Col Heatmap")) {
    browser_show(safePivot(cars, "cyl", "gear", "mpg", "Mean", r, heatmap_palette = "blue"))
    js <- "JSON.stringify($('table.pvtTable %s').map(function () { return this.style.backgroundColor || 'none'; }).get())"
    screen <- jsonlite::fromJSON(browser_eval(sprintf(js, "td.pvtVal, td.rowTotal")))
    screen <- matrix(screen, nrow = 3, byrow = TRUE)

    m <- as.matrix(safe_pivot_compute(cars, "cyl", "gear", "mpg", "Mean", totals = "row")$wide[-1])
    opts <- list(heatmap = TRUE, scope = names(which(safe_pivot_heatmap_renderers == r)),
                 palette = "blue", mode = "none", total_fill = NA_character_)
    excel <- safe_pivot_cell_styles(m, is.na(m), integer(), 4, opts)$fill

    expect_equal(is.na(excel), screen == "none", info = r, ignore_attr = TRUE)
    rgb <- function(x) sapply(regmatches(x, gregexpr("[0-9]+", x)), as.numeric)
    shown <- !is.na(excel)
    expect_lte(max(abs(grDevices::col2rgb(excel[shown]) - rgb(screen[shown]))), 1, label = r)
  }
})

test_that("shares in a stacked bar chart add up to 100% (instead of a pie)", {
  browser_show(safePivot(cars, "cyl", "gear", NULL, "Count as Fraction of Columns", "Stacked Bar Chart"))
  Sys.sleep(0.2)
  top <- browser_eval("(function () {
    var sum = {};
    document.querySelector('.js-plotly-plot').data.forEach(function (t) {
      t.x.forEach(function (x, i) { sum[x] = (sum[x] || 0) + (t.y[i] || 0); });
    });
    return Object.keys(sum).map(function (k) { return sum[k]; }).join(' ');
  })()")
  expect_equal(as.numeric(strsplit(top, " ")[[1]]), c(1, 1, 1))

  # The axis shows percent, as the table does, for both kinds of percentages.
  last_tick <- function(axis) {
    browser_eval(sprintf("$('.js-plotly-plot .%stick text').last().text()", axis))
  }
  expect_equal(last_tick("y"), "100%")
  browser_show(safePivot(cars, "cyl", "gear", "vs", "Zero % within Cell", "Horizontal Bar Chart"))
  Sys.sleep(0.2)
  expect_equal(last_tick("x"), "100%")
  browser_show(safePivot(cars, "cyl", "gear", "mpg", "Mean", "Bar Chart"))
  Sys.sleep(0.2)
  expect_no_match(last_tick("y"), "%")
})
