# Changelog

## safePivot 0.3.0

The table in R now equals the table on screen: every aggregator, total,
filter and order was compared in a real browser, cell by cell. That
changed some results, listed first.

### Results that changed

On ordinary data (numbers, text, factors, missing values, zeros) results
are those of 0.2.0. These cases differ:

- A factor that holds numbers counts by its labels. R used the hidden
  level codes: the mean of `factor(c(10, 20, 40))` was 2, now 23.3.
- `"Zero % of Row"`, `"of Column"`, `"of Total"` and the non-zero ones
  are `NA` for a cell without numbers in a row, column or table that has
  some (was 0). On screen, `"Sum as Fraction of ..."` is empty for such
  a cell (was 0%), as it was in R.
- `Inf` is a value but not a number, also on screen (was missing there).
- Dates and date-times are not numbers: numeric summaries are `NA` with
  a warning (R gave day numbers).
- Text equal to `missing_label` is missing in R too.
- `"CV %"` works for small numbers. R returned `NA` for means below
  about 1e-8.
- Only an exact 0 is marked as zero, on screen and in Excel (0.00001 was
  too).
- Filters on numbers such as 100000 or `0.1 + 0.2` now work in R.
- Numbers that agree to 15 significant digits form one group.
- Date-times with `show_missing_category = FALSE` are grouped in their
  own time zone on screen, not in UTC.
- `"List unique values"` gives numbers in numeric order.

### Order and shape of the result

- The columns of `wide` follow the factor levels (they came in order of
  first appearance), and text has a natural order (a1, a2, a10) in every
  locale.
- `wide` is always a plain data frame. Numbers in column names are
  written out (`100000`, was `1e+05`).
- A factor with one level stays a factor.
- Names that are already taken get a suffix: a row variable `b` next to
  a column level `b` gives `b` and `b.1`. This was an error.

### New

- `safe_pivot_compute(totals = TRUE)` adds the totals of the screen.
- `vals` may name several variables in
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md).
  The widget shows the first and says so (it silently ignored the
  others).
- [`safePivotExportUI()`](https://dongwenluo.github.io/safePivot/reference/safePivotExportUI.md)
  and
  [`safePivotExportServer()`](https://dongwenluo.github.io/safePivot/reference/safePivotExportUI.md):
  a Shiny module with the widget and download buttons for the table on
  screen.
- [`safe_pivot_write_xlsx()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_write_xlsx.md)
  writes number and percent formats, styles totals, gets `heatmap_scope`
  and `numeric_digits`, and follows the renderer that was on screen.
  `include_heatmap` and `include_conditional_format` are now `NULL` by
  default, which does this; for results that do not come from a widget
  both are applied, as before.
- Tables sorted with the arrows on screen are sorted the same way in R.
- Results have a class `safe_pivot` with a
  [`print()`](https://rdrr.io/r/base/print.html) method.
- `respect_factor_order` in
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md)
  and
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md).
- One help page lists all aggregators:
  [`` ?`safePivot-aggregators` ``](https://dongwenluo.github.io/safePivot/reference/safePivot-aggregators.md).

### Charts

- `"Multiple Pie Chart"` is removed. Its slices suggested parts of a
  whole, which means, medians and most other summaries are not, and it
  could not show zeros, missing or negative values. Use
  `"Stacked Bar Chart"`, for shares with an aggregator such as
  `"Count as Fraction of Columns"`.
- Plotly 4.4.0 (was 1.58.5, with known security problems). Its new
  button that uploads a chart to Plotly’s cloud is switched off.
- The axis of a percentage shows percent signs (fractions ran from 0 to
  1).
- The titles in `plotly_layout` are used; they caused an error or were
  lost.
- Horizontal bar charts and scatter charts named the wrong variable on
  an axis.
- Factor levels that look like numbers get an axis with only those
  levels.

### Fixes

- These work in all cases: `data.table` input, one-level factors without
  a missing category, column names with outer spaces, texts containing
  `" | "`, and grouping variables called `.value` or `all_n`.
- `aggregator = NULL` is an error
  ([`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md)
  silently used `"Median"`).

### Inside

- A new engine in base R: 100,000 groups in under a second (was 10).
  dplyr and tidyr are no longer needed, and openxlsx only for Excel
  files.
- The authors and licences of the bundled JavaScript are in
  `inst/COPYRIGHTS`.

## safePivot 0.2.0

- [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md)
  now applies the filters chosen in the browser (`inclusions` /
  `exclusions` in the Shiny config), so exported and report results
  match the on-screen pivot. The applied filters are returned in
  `res$config`.

- [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md)
  no longer refills a cleared row, column, or value field from the
  `default_*` arguments. Defaults are only used when `config` is `NULL`.

- [`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md)
  gains `inclusions` and `exclusions` arguments for starting filters,
  and
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md)
  gains matching `default_inclusions` / `default_exclusions`.

- The `min-height: 100%` rule now applies only to safePivot’s own
  container, not to every htmlwidget on the page.

### Look and layout

- New `unused_layout` argument in
  [`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md):
  `"top"`, `"left"`, or `"auto"` (default). Auto lists unused variables
  in a column on the left when their pills would not fit in one row
  (about 800px), so wide data no longer makes the whole widget very
  wide.

- Stronger text contrast: darker secondary text, borders and badge text.

- Rewrote `safePivot.css`: one set of colour tokens, no duplicate
  blocks, and far fewer `!important` rules. Variables are single pills
  (previously a pill inside a pill) with the type badge inside, drop
  zones are lighter, and the result table has a clean header, aligned
  numbers, row hover, and shaded totals. Filter boxes, dropdowns and
  sort buttons are restyled to match.

- Default font sizes are smaller: `ui_font_size = 14`,
  `pill_font_size = 14`, `table_font_size = 15`, `badge_font_size = 11`
  (were 16, 17, 18, 12).

### Documentation

- README (pkgdown home page) and both articles now include screenshots
  of the widget: table, heatmap, bar chart, type badges, factor order,
  conditional formatting, filters, the wide-data layout, and the Shiny
  export apps. The heatmap and chart examples now use `mtcars` (cyl x
  gear) so the pictures stay readable, and the chart example uses the
  correct argument `plot_default_height` (it used `plot_height`, which
  does not exist).

- `tools/doc-figures/` regenerates the screenshots from the documented
  code (R + Node/Playwright); see the header of `figures.R`.

- The aggregator and both sort-order buttons stay on one line in narrow
  layouts.

### Internals

- One aggregator table (`R/aggregators.R`) now drives both the R
  computations and the browser widget. The browser builds its
  aggregators from that table, so the two lists can no longer drift
  apart. The old names `"Missing %"` and `"Non-missing %"` are still
  accepted from R, but no longer appear twice in the dropdown.

- Grouping in
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md)
  uses `dplyr` with vectorised counts: about 3x faster for the
  missing/zero percentage and fraction aggregators on large data. Values
  are unchanged. Result rows are now ordered by the row variables, then
  the column variables (each row group stays together, as in the
  browser), and a numeric grouping variable with `NA` values gets an
  `NA` group instead of those rows being dropped.

### Bug fixes

- High/low conditional formatting now scales over data cells only.
  Totals were included, so they were always “high” and most cells came
  out “low”.

- Type badges are computed from the original data, so Date and date-time
  columns show `date` / `time` instead of `chr`.

- Charts are sized to the space right of the rows panel (and of the
  unused variables column, when it is on the left), so the legend is no
  longer clipped, and resizing keeps the chart options passed from R
  (`plot_default_height`, font sizes, `plotly_layout`, …).

- Removed panel-height syncing code that had no effect (`min-height`
  does not apply to table cells).

- Declared `Depends: R (>= 4.1.0)` (the code uses the native pipe) and
  cleaned up `.Rbuildignore`.

## safePivot 0.1.1

### Major stability update

- Stabilised the SafePivot R package after a full package-level review
  across R computation, data preparation, htmlwidget rendering, CSS
  layout, tests, export helpers, and documentation.

- Fixed count-fraction aggregators when row or column fields are empty.
  For example, `Count as Fraction of Total` now works when `rows` is
  supplied and `cols` is empty.

- Improved
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md)
  handling of empty cells, observed missing values, zero values, and
  non-zero values. Empty row-column combinations remain `NA`, while
  observed missing values and observed zero values are treated as
  distinct data-quality states.

- Updated `safe_pivot_prepare_data()` so missing-category replacement is
  applied safely to grouping variables while preserving numeric missing
  values for statistical summaries.

### Aggregators and data-quality summaries

- Added and stabilised numeric aggregators including `Count`, `Sum`,
  `Mean`, `Median`, `Min`, `Max`, `Range`, `Q1`, `Q3`, `IQR`,
  `Variance`, `SD`, `SE`, and `CV %`.

- Added and stabilised data-quality aggregators including `N missing`,
  `N non-missing`, `Missing % within Cell`, `Non-missing % within Cell`,
  `N zero`, `N non-zero`, `Zero % within Cell`, and
  `Non-zero % within Cell`.

- Added row, column, and total context percentages for missing,
  non-missing, zero, and non-zero summaries.

- Added and stabilised fraction aggregators including
  `Sum as Fraction of Total`, `Sum as Fraction of Rows`,
  `Sum as Fraction of Columns`, `Count as Fraction of Total`,
  `Count as Fraction of Rows`, and `Count as Fraction of Columns`.

### Renderers and layout

- Added lightweight Plotly renderer support for `Bar Chart`,
  `Stacked Bar Chart`, `Horizontal Bar Chart`,
  `Horizontal Stacked Bar Chart`, `Line Chart`, `Area Chart`,
  `Scatter Chart`, and `Multiple Pie Chart`.

- Kept Treemap out of the core package to keep SafePivot lightweight and
  compatible with the smaller Plotly bundle.

- Improved Plotly chart layout, including plot height, capped plot
  width, centred rendering, visible mode bar, clearer axis labels, tick
  labels, title text, and legend text.

- Improved RStudio Viewer sizing via htmlwidgets sizing policy so
  SafePivot uses more of the available vertical viewer space.

- Added compact table/heatmap mode and full-width chart mode.

### Heatmaps and formatting

- Restored heatmap palette behaviour for `Heatmap`, `Row Heatmap`, and
  `Col Heatmap`.

- Browser-side conditional formatting modes are available for table
  output: `"none"`, `"value"`, `"data_quality"`, and `"both"`.

- Conditional formatting is intentionally disabled for heatmap and
  Plotly chart renderers so SafePivot cell-colour classes do not
  overwrite heatmap palettes or chart rendering.

- Added optional styled Excel export via `openxlsx`, including
  heatmap-style colouring, zero cells, empty cells, and high/low value
  highlighting.

### Shiny and export

- Added Shiny configuration capture so the current drag-and-drop pivot
  state can be used for reproducible export and downstream analysis.

- Added export helpers for CSV, Excel, RDS, and RData outputs.

- Improved
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md)
  so Shiny-style config lists can fall back to sensible defaults when
  fields are empty or missing.

### User interface

- Added data-type badges for draggable variable names in the
  PivotTable.js UI, including numeric, integer, character, factor,
  ordered factor, Date, date-time, logical, list, and object types.

- Increased readability of dropdowns, variable pills, table cells, table
  headers, Plotly labels, and legends.

### Tests and maintenance

- Added regression tests for numeric aggregators, missing-value
  summaries, zero-value summaries, fraction aggregators, Shiny config
  parsing, exports, renderer validation, heatmap palette passing, and
  the original count-fraction bug.

- Cleaned package dependencies by keeping core runtime packages in
  `Imports` and moving optional development, Shiny, pkgdown, vignette,
  and Excel-related packages to `Suggests`.

## safePivot 0.1.0.9000

### Aggregators

- Added explicit missing and non-missing aggregators, including
  within-cell, row, column, and total percentages.

- Added zero and non-zero aggregators, including within-cell, row,
  column, and total percentages.

- Clarified aggregation semantics: empty pivot cells are treated as no
  data and remain `NA`; observed `NA` values are counted as missing;
  numeric zero values are counted separately from missing values.

- Reworked `Sum as Fraction of Total`, `Sum as Fraction of Rows`,
  `Sum as Fraction of Columns`, `Count as Fraction of Total`,
  `Count as Fraction of Rows`, and `Count as Fraction of Columns` so
  that denominators are calculated from explicit cell, row, column, and
  total summaries.

### Formatting and export

- Added browser-side conditional formatting modes: `"none"`, `"value"`,
  `"data_quality"`, and `"both"`.

- Added optional styled Excel export via `openxlsx`, including
  heatmap-style colouring, zero cells, empty cells, and high/low value
  highlighting.

- Added data-type badges for draggable variable names in the
  PivotTable.js UI, including numeric, integer, character, factor,
  ordered factor, Date, date-time, logical, list, and object types.

### Documentation

- Expanded README and Shiny vignette documentation for aggregation
  rules, config-based export, styled Excel export, conditional
  formatting, and data-type badges.

### Tests

- Added tests for sum fractions, count fractions, missing-value
  percentages, zero-value percentages, empty-cell behaviour, and XLSX
  export options.

## safePivot 0.1.0

### New features

- Added
  [`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md),
  an htmlwidget wrapper around PivotTable.js for drag-and-drop pivot
  tables in R.

- Added Shiny support through
  [`safePivotOutput()`](https://dongwenluo.github.io/safePivot/reference/safePivotOutput.md)
  and
  [`renderSafePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivotOutput.md).

- Added R-side pivot computation with
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md).

- Added Shiny config-based export support with
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md).

- Added CSV, Excel, RDS, and RData export helpers.

- Added support for missing-value display and missingness aggregators.

- Added support for R factor-level ordering.

- Added row and column totals on/off options.

- Added heatmap palettes and browser-side conditional formatting.

- Added package examples, README quick-start, and pkgdown website.

### Initial aggregators

- Added count, unique-value, missingness, numeric-summary, distribution,
  and fraction aggregators, including `Count`, `Count unique`,
  `List unique values`, `N non-missing`, `N missing`, `Sum`, `Mean`,
  `Median`, `Min`, `Max`, `Range`, `Q1`, `Q3`, `IQR`, `Variance`, `SD`,
  `SE`, `CV %`, `Sum as Fraction of Total`, `Sum as Fraction of Rows`,
  `Sum as Fraction of Columns`, `Count as Fraction of Total`,
  `Count as Fraction of Rows`, and `Count as Fraction of Columns`.

### Related work

- Acknowledges `rpivotTable` as related prior work for bringing
  PivotTable.js-style drag-and-drop pivot tables to R.

- Acknowledges PivotTable.js by Nicolas Kruchten as the JavaScript
  pivot-table library underlying the browser-side UI.
