# Write a pivot result to an Excel workbook

Writes the wide table with the number formats and colours of the screen.
Needs the package openxlsx.

## Usage

``` r
safe_pivot_write_xlsx(
  x,
  file,
  sheet = "safePivot",
  include_heatmap = NULL,
  include_conditional_format = NULL,
  conditional_format_mode = "both",
  heatmap_palette = "blue_white_red",
  high_threshold = 0.85,
  low_threshold = 0.15,
  empty_fill = "#E5E7EB",
  zero_fill = "#FEF3C7",
  high_fill = "#FFF7ED",
  low_fill = "#EFF6FF",
  overwrite = TRUE,
  heatmap_scope = NULL,
  numeric_digits = 3
)
```

## Arguments

- x:

  A result of
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md)
  or
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md),
  or a data frame.

- file:

  Output `.xlsx` file path.

- sheet:

  Worksheet name.

- include_heatmap, include_conditional_format:

  Colour the cells as a heatmap, and mark high, low, zero and empty
  cells? `NULL` (the default) does as the screen did, when `x` comes
  from a widget: a heatmap for the heatmap renderers, marks for the
  others. Without a widget, both.

- conditional_format_mode:

  One of `"none"`, `"value"`, `"data_quality"`, or `"both"`; see
  [`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md).

- heatmap_palette:

  Heatmap palette. One of `"blue"`, `"yellow_orange"`, `"green"`,
  `"green_red"`, or `"blue_white_red"`.

- high_threshold, low_threshold:

  Relative thresholds from 0 to 1 for high and low values.

- empty_fill, zero_fill, high_fill, low_fill:

  Fill colours of cells without a value, of zeros, and of high and low
  values.

- overwrite:

  Whether to overwrite an existing file.

- heatmap_scope:

  Scale the heatmap colours over the whole `"table"`, within each
  `"row"`, or within each `"col"`umn. `NULL` (the default) follows the
  renderer on screen, else the whole table.

- numeric_digits:

  Number of decimals shown for numbers. The cells keep their full
  precision.

## Value

Invisibly returns `file`.

## Details

Percentages are written as numbers from 0 to 100 with a percent sign in
the format. With several value variables, each has its own colour scale.
Totals are bold; in a heatmap they are coloured on their own scale.

## Examples

``` r
res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean", totals = TRUE)
file <- tempfile(fileext = ".xlsx")
safe_pivot_write_xlsx(res, file, heatmap_scope = "row", heatmap_palette = "green")
```
