# Getting started with safePivot

safePivot shows a pivot table in the browser that you change by dragging
variables, and computes the same table in R. Three cases that pivot
tables often mix up are kept apart: a combination **without records**, a
**missing** value, and a **zero**.

## The table on screen

``` r

library(safePivot)

safePivot(iris, rows = "Species", vals = "Sepal.Length", aggregator = "Median")
```

![safePivot table: Species in rows, median Sepal.Length per
species](figures/basic.png)

safePivot table: Species in rows, median Sepal.Length per species

Drag variables to the rows (left) or the columns (top), and choose the
aggregator and the value variable above the rows. Click the triangle of
a variable to filter its values. A badge shows the type of each
variable: number, integer, factor, ordered factor, text, logical, date
or date-time.

![Variables with a badge for their type](figures/badges.png)

Variables with a badge for their type

## The same table in R

``` r

safe_pivot_compute(
  mtcars,
  rows = "cyl", cols = "gear", vals = "mpg",
  aggregator = "Mean",
  totals = TRUE
)
#> <safe_pivot> Mean of mpg
#> rows:    cyl
#> columns: gear
#> 
#>     cyl        3        4     5   Totals
#>       4 21.50000 26.92500 28.20 26.66364
#>       6 19.75000 19.75000 19.70 19.74286
#>       8 15.05000       NA 15.40 15.10000
#>  Totals 16.10667 24.53333 21.38 20.09062
```

The result is a list. `wide` is the table as on screen, `long` has one
line per cell, and `config` holds the settings.

``` r

res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean")
res$long
#>   cyl gear .value
#> 1   4    3 21.500
#> 2   4    4 26.925
#> 3   4    5 28.200
#> 4   6    3 19.750
#> 5   6    4 19.750
#> 6   6    5 19.700
#> 7   8    3 15.050
#> 8   8    5 15.400
```

Totals are computed from the records, as on screen: the total of a row
of means is the mean of all its records, not the mean of the means.

With several value variables, each gets a block of columns:

``` r

safe_pivot_compute(mtcars, "cyl", vals = c("mpg", "hp"), aggregator = "Median")$wide
#>   cyl  mpg    hp
#> 1   4 26.0  91.0
#> 2   6 19.7 110.0
#> 3   8 15.2 192.5
```

## Empty, missing and zero

``` r

quality <- data.frame(
  row = c("A", "A", "A", "B", "B", "C"),
  col = c("X", "X", "Y", "X", "Y", "X"),
  y   = c(0, 1, NA, 0, 5, NA)
)
```

`A x Y` and `C x X` have a record whose value is missing. `C x Y` has no
record.

``` r

safe_pivot_compute(quality, "row", "col", "y", "N missing")$wide
#>   row X  Y
#> 1   A 0  1
#> 2   B 0  0
#> 3   C 1 NA
safe_pivot_compute(quality, "row", "col", "y", "N zero")$wide
#>   row X  Y
#> 1   A 1  0
#> 2   B 1  0
#> 3   C 0 NA
```

A cell without numbers has no percentage of zeros: it is `NA`, not 0.

``` r

safe_pivot_compute(quality, "row", "col", "y", "Zero % within Cell")$wide
#>   row   X  Y
#> 1   A  50 NA
#> 2   B 100  0
#> 3   C  NA NA
```

In a plain table, zeros are yellow, the highest values orange, the
lowest blue, and cells with nothing to show are hatched:

``` r

safePivot(quality, rows = "row", cols = "col", vals = "y", aggregator = "Sum")
```

![Conditional formatting: zero cell in yellow, highest value in orange,
empty cells hatched](figures/conditional-format.png)

Conditional formatting: zero cell in yellow, highest value in orange,
empty cells hatched

All aggregators are listed in
[`` ?`safePivot-aggregators` ``](https://dongwenluo.github.io/safePivot/reference/safePivot-aggregators.md).

## Heatmaps and charts

``` r

safePivot(
  mtcars,
  rows = "cyl", cols = "gear", vals = "mpg", aggregator = "Mean",
  renderer = "Heatmap", heatmap_palette = "green"
)
```

![Heatmap of mean mpg by cylinders and gears](figures/heatmap.png)

Heatmap of mean mpg by cylinders and gears

`"Heatmap"` scales the colours over the whole table, `"Row Heatmap"` and
`"Col Heatmap"` within each row or column. The palettes are `"blue"`,
`"yellow_orange"`, `"green"`, `"blue_white_red"` and `"green_red"`.

``` r

safePivot(
  mtcars,
  rows = "cyl", cols = "gear", vals = "mpg", aggregator = "Mean",
  renderer = "Bar Chart", plot_default_height = 520,
  plotly_layout = list(title = "Fuel use", yaxis = list(title = "Miles per gallon"))
)
```

![Bar chart of mean mpg by gears, one bar per cylinder
count](figures/chart.png)

Bar chart of mean mpg by gears, one bar per cylinder count

The other charts are `"Stacked Bar Chart"`, `"Horizontal Bar Chart"`,
`"Horizontal Stacked Bar Chart"`, `"Line Chart"`, `"Area Chart"` and
`"Scatter Chart"`. There is no pie chart: its slices suggest parts of a
whole, which means, medians and most other summaries are not. To show
shares, use `"Stacked Bar Chart"` with `"Count as Fraction of Columns"`
or `"Sum as Fraction of Columns"`.

## Order of rows and columns

Factors keep the order of their levels. Numbers come in numeric order,
and text in natural order: `a1`, `a2`, `a10`.

``` r

trial <- data.frame(
  dose = factor(c("low", "high", "none", "low"), levels = c("none", "low", "high")),
  plot = c("a10", "a2", "a1", "a2"),
  yield = c(12, 15, 9, 13)
)
safe_pivot_compute(trial, "plot", "dose", "yield", "Mean")$wide
#>   plot none low high
#> 1   a1    9  NA   NA
#> 2   a2   NA  13   15
#> 3  a10   NA  12   NA
```

## Starting filters and layout

``` r

safePivot(
  iris,
  rows = "Species", vals = "Sepal.Length", aggregator = "Mean",
  exclusions = list(Species = "setosa")
)
```

![Filter box for Species with setosa unticked; the table shows only
versicolor and virginica](figures/filters.png)

Filter box for Species with setosa unticked; the table shows only
versicolor and virginica

`inclusions` works the other way round: only the listed values start
ticked.

Data with many variables get them listed on the left, so that the page
does not grow wide. `unused_layout = "left"` or `"top"` sets this
yourself.

![Unused mtcars variables listed in a column on the left of the
table](figures/wide-layout.png)

Unused mtcars variables listed in a column on the left of the table

## Export

``` r

res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean", totals = TRUE)

csv <- tempfile(fileext = ".csv")
safe_pivot_write_csv(res, csv)

xlsx <- tempfile(fileext = ".xlsx")
safe_pivot_write_xlsx(res, xlsx, heatmap_palette = "green")
```

[`safe_pivot_write_rds()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_write_rds.md)
and
[`safe_pivot_write_rdata()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_write_rds.md)
keep the R object. To export what a user made on screen, see
[`vignette("using-safePivot-in-shiny")`](https://dongwenluo.github.io/safePivot/articles/using-safePivot-in-shiny.md).
