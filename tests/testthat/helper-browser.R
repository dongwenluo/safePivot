# Helpers for the browser parity tests: show a widget in headless Chromium and
# read back what is on screen, to compare it with the R result cell by cell.
#
# They are skipped on CRAN and where chromote or a browser is missing. Set
# SAFEPIVOT_REQUIRE_BROWSER=true (as the CI parity job does) to turn a missing
# browser into a failure, so the tests cannot be skipped unnoticed.

browser_env <- new.env(parent = emptyenv())

skip_if_no_browser <- function() {
  testthat::skip_on_cran()

  if (is.null(browser_env$session)) {
    browser_env$session <- tryCatch(
      {
        if (is.null(chromote::find_chrome())) stop("no Chrome or Chromium found")
        # Needed in containers (root user, small /dev/shm).
        chromote::set_chrome_args(unique(c(
          chromote::default_chrome_args(), "--no-sandbox", "--disable-dev-shm-usage"
        )))
        s <- chromote::ChromoteSession$new(width = 1200, height = 900)
        browser_close_at_end(s)
        s
      },
      error = function(e) conditionMessage(e)
    )
  }

  if (is.character(browser_env$session)) {
    if (identical(Sys.getenv("SAFEPIVOT_REQUIRE_BROWSER"), "true")) {
      stop("A browser is required but not available: ", browser_env$session)
    }
    testthat::skip(paste("No browser:", browser_env$session))
  }

  invisible(browser_env$session)
}

# Close the browser when R ends.
browser_close_at_end <- function(session) {
  reg.finalizer(browser_env, function(e) try(session$parent$close(), silent = TRUE), onexit = TRUE)
}

browser_eval <- function(js, await = FALSE) {
  s <- skip_if_no_browser()
  out <- s$Runtime$evaluate(js, awaitPromise = await, returnByValue = TRUE, timeout_ = 60)
  if (!is.null(out$exceptionDetails)) {
    stop("JavaScript error: ", out$exceptionDetails$exception$description)
  }
  out$result$value
}

# Show a widget and wait until the pivot table (or an error box) is there.
# Wait until the widget has finished a change. PivotTable.js dims the table
# until it has redrawn it; the marks and badges follow in a timer of 0 ms, so
# they are there after the next pause. No fixed time: machines differ.
settled_js <- "async function settled() {
  var pause = function (ms) { return new Promise(function (ok) { setTimeout(ok, ms); }); };
  for (var n = 0; n < 1000; n++) {
    var area = document.querySelector('.html-widget .pvtRendererArea');
    if (area && area.children.length && area.style.opacity !== '0.5') break;
    if (document.querySelector('.safePivot-error')) break;
    await pause(10);
  }
  await pause(10);
}"

browser_settle <- function() {
  browser_eval(paste0("(async function () {", settled_js, "; await settled(); return true; })()"),
               await = TRUE)
}

browser_show <- function(widget) {
  s <- skip_if_no_browser()
  dir <- tempfile("safePivot-page-")
  dir.create(dir)
  file <- file.path(dir, "index.html")
  htmlwidgets::saveWidget(widget, file, selfcontained = FALSE, libdir = "lib")

  # Collect uncaught errors and warnings from the first script on.
  html <- readLines(file, warn = FALSE, encoding = "UTF-8")
  trap <- paste0(
    "<script>window.pageErrors=[];",
    "window.addEventListener('error',function(e){pageErrors.push(String(e.message))});",
    "(function(w){console.warn=function(){",
    "pageErrors.push(Array.prototype.map.call(arguments,String).join(' '));",
    "w.apply(console,arguments);}})(console.warn);</script>"
  )
  html <- sub("<head>", paste0("<head>", trap), html, fixed = TRUE)
  writeLines(html, file, useBytes = TRUE)

  loaded <- s$Page$loadEventFired(wait_ = FALSE)
  s$Page$navigate(paste0("file://", normalizePath(file, winslash = "/")), wait_ = FALSE)
  s$wait_for(loaded)

  browser_settle()
  invisible(s)
}

browser_errors <- function() {
  as.character(unlist(browser_eval(
    "pageErrors.concat($('.safePivot-error').map(function(){return $(this).text()}).get())"
  )))
}

# Choose each aggregator in turn, as a user would, and read the table.
# Returns a named list of tables from read_table().
browser_tables <- function(widget, aggregators) {
  browser_show(widget)
  browser_read(aggregators)
}

# The same for the widget that is already there.
browser_read <- function(aggregators) {
  js <- sprintf("(async function (names) {
    %s
    var el = document.querySelector('.html-widget');
    var out = [];
    await settled();
    for (var k = 0; k < names.length; k++) {
      var box = $(el).find('.pvtAggregator');
      if (box.val() !== names[k]) {
        box.val(names[k]);
        if (box.val() !== names[k]) throw new Error('not in the list: ' + names[k]);
        box.trigger('change');
        await settled();
      }
      var pick = function (css) {
        return $(el).find('table.pvtTable ' + css).map(function () {
          var at = /row(\\d+) col(\\d+)/.exec(this.className);
          return {i: at ? +at[1] : null, j: at ? +at[2] : null,
                  value: this.getAttribute('data-value'), text: $(this).text(),
                  css: this.className};
        }).get();
      };
      out.push({
        shown: el.safePivotLastConfig.aggregatorName,
        cells: pick('td.pvtVal'), row_totals: pick('td.rowTotal'),
        col_totals: pick('td.colTotal'), grand: pick('td.pvtGrandTotal'),
        rows: $(el).find('th.pvtRowLabel').map(function () { return $(this).text(); }).get(),
        cols: $(el).find('th.pvtColLabel').map(function () { return $(this).text(); }).get()
      });
    }
    return JSON.stringify(out);
  })(%s)", settled_js, jsonlite::toJSON(as.list(aggregators), auto_unbox = TRUE))
  out <- jsonlite::fromJSON(browser_eval(js, await = TRUE), simplifyVector = FALSE)
  stopifnot(identical(vapply(out, `[[`, "", "shown"), aggregators))
  names(out) <- aggregators
  lapply(out, read_table)
}

read_table <- function(x) {
  value <- function(cells) {
    v <- vapply(cells, function(z) z$value %||% "null", "")
    v[v == "null"] <- NA
    v
  }
  i <- vapply(x$cells, function(z) z$i + 1, 0)
  j <- vapply(x$cells, function(z) z$j + 1, 0)
  m <- matrix(NA_character_, max(0, i), max(0, j))
  m[cbind(i, j)] <- value(x$cells)
  css <- m
  css[cbind(i, j)] <- vapply(x$cells, `[[`, "", "css")
  list(
    cells = m, css = css,
    row_totals = value(x$row_totals), col_totals = value(x$col_totals), grand = value(x$grand),
    rows = as.character(unlist(x$rows)), cols = as.character(unlist(x$cols))
  )
}

# The configuration the widget reports to Shiny.
browser_config <- function() {
  jsonlite::fromJSON(
    browser_eval("JSON.stringify(document.querySelector('.html-widget').safePivotLastConfig)"),
    simplifyVector = FALSE
  )
}

`%||%` <- function(x, y) if (is.null(x)) y else x

# The browser holds fractions as 0-1 and shows them as percent; R gives percent.
browser_number <- function(x, aggregator) {
  if (aggregator == "List unique values") return(x)
  out <- as.numeric(x)
  if (grepl("as Fraction of", aggregator)) 100 * out else out
}

all_aggregators <- function() {
  w <- safePivot(data.frame(a = 1:2))
  vapply(w$x$aggregator_info, `[[`, "", "name")
}

# Compare every aggregator on screen with safe_pivot_compute(): same rows and
# columns in the same order, the same values, the same empty cells.
expect_parity <- function(data, rows, cols = NULL, vals, aggregators = all_aggregators(),
                          ..., label = "") {
  # The value box is emptied by aggregators that need no value: do those last.
  no_value <- grepl("^Count( as|$)", aggregators)
  aggregators <- c(aggregators[!no_value], aggregators[no_value])

  shown <- browser_tables(
    safePivot(data, rows = rows, cols = cols, vals = vals, aggregator = aggregators[[1]], ...),
    aggregators
  )
  args <- list(...)
  args <- args[intersect(names(args), names(formals(safe_pivot_compute)))]

  bad <- character()
  for (agg in aggregators) {
    problem <- tryCatch(
      {
        res <- suppressWarnings(do.call(safe_pivot_compute, c(
          list(data, rows = rows, cols = cols, vals = vals, aggregator = agg), args
        )))
        table_difference(shown[[agg]], res, rows, cols, agg) %||%
          totals_difference(shown[[agg]], data, rows, cols, vals, agg, args)
      },
      error = function(e) paste("error:", conditionMessage(e))
    )
    if (!is.null(problem)) bad <- c(bad, paste0(agg, ": ", problem))
  }

  testthat::expect(
    length(bad) == 0,
    paste0(label, ": ", length(bad), " of ", length(aggregators),
           " aggregators differ from the browser\n", paste(utils::head(bad, 6), collapse = "\n"))
  )
  invisible(shown)
}

# NULL when the table on screen equals the R result, else a description.
table_difference <- function(shown, res, rows, cols, agg) {
  wide <- as.data.frame(res$wide)
  # A table without column variables has one column, holding the row totals.
  screen <- if (length(cols)) shown$cells else matrix(shown$row_totals, ncol = 1)
  mine <- wide[seq_along(wide) > length(rows)]

  if (!identical(dim(screen), dim(mine))) {
    return(sprintf("browser %s cells, R %s", paste(dim(screen), collapse = "x"),
                   paste(dim(mine), collapse = "x")))
  }
  if (length(rows) == 1 && !same_labels(shown$rows, wide[[1]])) {
    return(paste0("rows: browser ", paste(shown$rows, collapse = ","), "; R ",
                  paste(wide[[1]], collapse = ",")))
  }
  if (length(cols) == 1 && !same_labels(shown$cols, names(mine))) {
    return(paste0("columns: browser ", paste(shown$cols, collapse = ","), "; R ",
                  paste(names(mine), collapse = ",")))
  }

  b <- browser_number(as.vector(screen), agg)
  r <- unlist(lapply(mine, function(x) if (agg == "List unique values") as.character(x) else as.numeric(x)),
              use.names = FALSE)
  same <- same_values(b, r)
  if (all(same)) return(NULL)
  k <- which(!same)[[1]]
  sprintf("%d of %d cells, first: browser %s, R %s", sum(!same), length(same), b[[k]], r[[k]])
}

# NULL when the totals on screen equal those of R, in `wide` and in `totals`.
totals_difference <- function(shown, data, rows, cols, vals, agg, args) {
  res <- suppressWarnings(do.call(safe_pivot_compute, c(
    list(data, rows = rows, cols = cols, vals = vals, aggregator = agg, totals = TRUE), args
  )))
  wide <- as.list(res$wide)
  n <- nrow(res$wide)
  mine <- unname(wide[-seq_along(rows)])
  last <- mine[[length(mine)]]
  # The grand total closes the row of column totals; without column variables
  # it is that whole row.
  pairs <- list(
    "row totals" = list(shown$row_totals, last[-n]),
    "row totals (long)" = list(shown$row_totals, res$totals$row$.value),
    "grand total" = list(shown$grand, last[[n]]),
    "grand total (long)" = list(shown$grand, res$totals$grand$.value)
  )
  if (length(cols)) {
    pairs[["column totals"]] <- list(
      shown$col_totals, vapply(mine[-length(mine)], function(x) as.character(x[[n]]), "")
    )
    pairs[["column totals (long)"]] <- list(shown$col_totals, res$totals$col$.value)
  }
  for (what in names(pairs)) {
    p <- pairs[[what]]
    b <- browser_number(p[[1]], agg)
    r <- if (is.character(b)) as.character(p[[2]]) else as.numeric(p[[2]])
    if (length(b) != length(r) || !all(same_values(b, r))) {
      return(paste0(what, ": browser ", paste(utils::head(b, 4), collapse = ", "),
                    "; R ", paste(utils::head(r, 4), collapse = ", ")))
    }
  }
  NULL
}

# Element by element: both empty, or equal up to rounding error.
same_values <- function(b, r) {
  is.na(b) == is.na(r) & (is.na(b) | if (is.character(b)) b == r else {
    abs(b - r) <= 1e-9 * pmax(abs(b), abs(r))
  })
}

# Labels on screen and in R. R may write a number in another way, writes NA
# where the screen has "null", TRUE for "true", "(blank)" for no text, and adds
# .1 to a column name that is already taken.
same_labels <- function(screen, r) {
  if (is.numeric(r)) {
    screen[screen == "null"] <- NA
    return(isTRUE(all.equal(as.numeric(screen), r)))
  }
  r <- as.character(r)
  r[is.na(r)] <- "null"
  screen[screen == ""] <- "(blank)"
  r[r == ""] <- "(blank)"
  plain <- function(x) sub("^null$", "na", tolower(x))
  length(screen) == length(r) &&
    all(plain(screen) == plain(r) | plain(screen) == plain(sub("[.][0-9]+$", "", r)))
}
