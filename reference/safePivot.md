# Safe drag-and-drop pivot table htmlwidget

Create an interactive drag-and-drop pivot table using PivotTable.js,
with safer numeric aggregators, missing-value handling, factor-level
ordering, heatmap renderers, conditional formatting, and Shiny support.

## Usage

``` r
safePivot(
  data,
  rows = NULL,
  cols = NULL,
  vals = NULL,
  aggregator = "Count",
  renderer = "Table",
  missing_label = "(Missing)",
  show_missing_category = TRUE,
  respect_factor_order = TRUE,
  numeric_digits = 3,
  show_row_totals = TRUE,
  show_col_totals = TRUE,
  heatmap_palette = "green",
  show_type_badges = TRUE,
  conditional_format = TRUE,
  conditional_format_mode = "both",
  high_threshold = 0.85,
  low_threshold = 0.15,
  ui_font_size = 14,
  pill_font_size = 14,
  table_font_size = 15,
  badge_font_size = 11,
  plot_default_height = 620,
  plot_min_height = 520,
  plot_max_width = 1150,
  plot_font_size = 16,
  plot_title_size = 20,
  axis_title_size = 16,
  axis_tick_size = 14,
  legend_font_size = 14,
  plotly_layout = NULL,
  plotly_config = NULL,
  max_rows = 1e+05,
  unused_layout = c("auto", "left", "top"),
  inclusions = NULL,
  exclusions = NULL,
  width = "100%",
  height = NULL
)
```

## Arguments

- data:

  A data frame.

- rows:

  Character vector of initial row variables.

- cols:

  Character vector of initial column variables.

- vals:

  Name of the initial value variable. The widget shows one value
  variable at a time: of several, the first (with a message).

- aggregator:

  Initial aggregator; see
  [safePivot-aggregators](https://dongwenluo.github.io/safePivot/reference/safePivot-aggregators.md).

- renderer:

  Initial renderer. One of `"Table"`, `"Heatmap"`, `"Row Heatmap"`,
  `"Col Heatmap"`, `"Bar Chart"`, `"Stacked Bar Chart"`,
  `"Horizontal Bar Chart"`, `"Horizontal Stacked Bar Chart"`,
  `"Line Chart"`, `"Area Chart"`, or `"Scatter Chart"`.

- missing_label:

  Label for missing categorical values. Text equal to this label is a
  missing value too.

- show_missing_category:

  Show missing text, factor levels and dates as a category with the name
  `missing_label`? If `FALSE` they form an `NA` group.

- respect_factor_order:

  Order factors by their levels? If `FALSE` they are ordered as text.

- numeric_digits:

  Number of decimals shown (0 to 15).

- show_row_totals:

  Whether to show row totals in table renderers.

- show_col_totals:

  Whether to show column totals in table renderers.

- heatmap_palette:

  Heatmap palette. One of `"blue"`, `"yellow_orange"`, `"green"`,
  `"blue_white_red"`, or `"green_red"`.

- show_type_badges:

  Whether to show small data-type badges beside draggable variable names
  in the pivot UI.

- conditional_format:

  Whether to apply browser-side conditional formatting to pivot table
  cells.

- conditional_format_mode:

  Conditional formatting mode. One of `"none"`, `"value"`,
  `"data_quality"`, or `"both"`. `"none"` applies no extra formatting.
  `"value"` highlights high and low values, `"data_quality"` highlights
  cells that are exactly zero, and `"both"` does both. With all but
  `"none"`, cells with nothing to show are hatched.

- high_threshold:

  Relative threshold for high-value cell formatting. Values are scaled
  from 0 to 1 within the displayed pivot table.

- low_threshold:

  Relative threshold for low-value cell formatting. Values are scaled
  from 0 to 1 within the displayed pivot table.

- ui_font_size, pill_font_size, table_font_size, badge_font_size:

  Font sizes used by the browser UI, draggable variable pills, pivot
  table, and type badges.

- plot_default_height, plot_min_height, plot_max_width:

  Default Plotly chart sizing controls used by chart renderers.

- plot_font_size, plot_title_size, axis_title_size, axis_tick_size,
  legend_font_size:

  Font sizes used by Plotly chart renderers.

- plotly_layout:

  Optional named list of Plotly layout values merged into the default
  chart layout. Your values win, also for titles:
  `list(title = "My title", yaxis = list(title = "Yield (t/ha)"))`.

- plotly_config:

  Optional named list of Plotly config values merged into the default
  chart config.

- max_rows:

  Maximum number of rows allowed for browser-side pivoting.

- unused_layout:

  Where variables not yet used are listed: `"top"` (a row above the
  table), `"left"` (a column beside the table), or `"auto"` (the
  default), which uses the left column when the variable pills would not
  fit in one row of roughly 800px. Use `"left"` for wide data so the
  page does not become very wide.

- inclusions, exclusions:

  Optional starting filters, as named lists of values per variable (the
  same format PivotTable.js uses), for example
  `exclusions = list(Species = "setosa")`. A value in `exclusions`
  starts unticked in that variable's filter box; when a variable has
  `inclusions`, only those values start ticked. Missing values are
  written as `missing_label` for categorical variables and `"null"`
  otherwise. Pass the same lists as `default_inclusions` /
  `default_exclusions` to
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md)
  so R matches the browser before the widget reports its state.

- width:

  Widget width.

- height:

  Widget height.

## Value

An htmlwidget object.

## Examples

``` r
if (interactive()) {
  safePivot(
    iris,
    rows = "Species",
    vals = "Sepal.Length",
    aggregator = "Median",
    renderer = "Heatmap"
  )
}
```
