# Compute a pivot table in R

Gives the table that
[`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md)
shows for the same settings: the same rows and columns, in the same
order, with the same values.

## Usage

``` r
safe_pivot_compute(
  data,
  rows = NULL,
  cols = NULL,
  vals = NULL,
  aggregator = "Median",
  missing_label = "(Missing)",
  show_missing_category = TRUE,
  respect_factor_order = TRUE,
  totals = FALSE
)
```

## Arguments

- data:

  A data frame.

- rows, cols:

  Names of the row and column variables.

- vals:

  Name of the value variable, or of several. Not needed for `"Count"`
  and the count fractions.

- aggregator:

  Aggregator name; see
  [safePivot-aggregators](https://dongwenluo.github.io/safePivot/reference/safePivot-aggregators.md).

- missing_label:

  Label for missing categorical values. Text equal to this label is a
  missing value too.

- show_missing_category:

  Show missing text, factor levels and dates as a category with the name
  `missing_label`? If `FALSE` they form an `NA` group.

- respect_factor_order:

  Order factors by their levels? If `FALSE` they are ordered as text.

- totals:

  Add totals? `TRUE` for all; `"row"` for the total of each row (the
  last column of `wide`), `"col"` for the total of each column (the last
  row). Totals are computed from the records, not from the cells: the
  total of `"Mean"` is the mean of all records of that row.

## Value

A list of class `safe_pivot` with

- `long`: a data frame with one line per cell that has records, holding
  the row and column variables and `.value`;

- `wide`: a data frame laid out as the table on screen. With `totals`,
  the last row and column are called `Totals`; the first row variable
  then becomes text, unless it is a factor;

- `totals`: `NULL`, or a list of data frames `row`, `col` and `grand`;

- `config`: the settings used;

- `layout`: which columns and rows of `wide` hold what, used for export.

## What counts as missing, a number, and zero

- Missing: `NA`, `NaN`, blank text, the texts `"NA"`, `"NaN"`, `"null"`,
  `"undefined"` and `"-"`, and `missing_label`.

- Numbers: finite numbers, logical values (0 and 1), and text or factor
  labels that hold a number. A factor counts by its labels, not by its
  level codes. `Inf` is a value but not a number. Dates are not numbers:
  numeric summaries of them are `NA`, with a warning.

- Zero: exactly 0.

## Empty, missing and zero

A combination of row and column without records is `NA` in `wide` and
absent from `long`. A record whose value is missing counts in
`"N missing"`. A cell without numbers has no numeric summary, no
percentage of zeros and no fraction of a sum: these are `NA`, never 0.
Percentages run from 0 to 100.

## Order and names

Groups come in the order of the factor levels, then numbers, then text
with the numbers in it read as numbers (`a1`, `a2`, `a10`), then `NA`.
The columns of `wide` are named by the values of the column variables,
joined by `" | "`; a name that is already taken gets a suffix (`.1`,
`.2`).

## Several value variables

`long` gets a column `.variable`, and `wide` one block of columns per
variable, named `variable | column`. The widget shows one variable at a
time.

## See also

[`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md)
for the state of a widget in Shiny,
[`safe_pivot_write_xlsx()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_write_xlsx.md)
and
[`safe_pivot_write_csv()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_write_csv.md)
for export.

## Examples

``` r
safe_pivot_compute(mtcars, rows = "cyl", cols = "gear", vals = "mpg",
                   aggregator = "Mean")$wide
#>   cyl     3      4    5
#> 1   4 21.50 26.925 28.2
#> 2   6 19.75 19.750 19.7
#> 3   8 15.05     NA 15.4

# Missing is not zero: B has one missing value, C no record at all.
d <- data.frame(plot = c("A", "A", "B"), site = c("x", "y", "x"),
                yield = c(0, 5, NA))
safe_pivot_compute(d, "plot", "site", "yield", "N zero")$wide
#>   plot x  y
#> 1    A 1  0
#> 2    B 0 NA
safe_pivot_compute(d, "plot", "site", "yield", "N missing")$wide
#>   plot x  y
#> 1    A 0  0
#> 2    B 1 NA

# Totals, and two value variables.
safe_pivot_compute(mtcars, "cyl", "gear", c("mpg", "hp"), "Mean", totals = TRUE)$wide
#>      cyl  mpg | 3  mpg | 4 mpg | 5 mpg | Totals   hp | 3 hp | 4 hp | 5
#> 1      4 21.50000 26.92500   28.20     26.66364  97.0000   76.0  102.0
#> 2      6 19.75000 19.75000   19.70     19.74286 107.5000  116.5  175.0
#> 3      8 15.05000       NA   15.40     15.10000 194.1667     NA  299.5
#> 4 Totals 16.10667 24.53333   21.38     20.09062 176.1333   89.5  195.6
#>   hp | Totals
#> 1    82.63636
#> 2   122.28571
#> 3   209.21429
#> 4   146.68750
```
