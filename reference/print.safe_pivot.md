# Print a pivot result

Shows what was computed, the filters that were applied, and the wide
table.

## Usage

``` r
# S3 method for class 'safe_pivot'
print(x, n = 20, ...)
```

## Arguments

- x:

  A result of
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md).

- n:

  Number of rows to show.

- ...:

  Passed on to [`print()`](https://rdrr.io/r/base/print.html) for data
  frames.

## Value

Invisibly returns `x`.

## Examples

``` r
print(safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean", totals = TRUE), digits = 3)
#> <safe_pivot> Mean of mpg
#> rows:    cyl
#> columns: gear
#> 
#>     cyl    3    4    5 Totals
#>       4 21.5 26.9 28.2   26.7
#>       6 19.8 19.8 19.7   19.7
#>       8 15.1   NA 15.4   15.1
#>  Totals 16.1 24.5 21.4   20.1
```
