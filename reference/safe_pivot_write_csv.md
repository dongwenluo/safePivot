# Write a pivot result to CSV

Write a pivot result to CSV

## Usage

``` r
safe_pivot_write_csv(pivot_result, file, which = c("wide", "long"))
```

## Arguments

- pivot_result:

  A result of
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md)
  or
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md).

- file:

  Output file path.

- which:

  Which result table to write: `"wide"` or `"long"`.

## Value

Invisibly returns `file`.

## Examples

``` r
res <- safe_pivot_compute(mtcars, "cyl", "gear", "mpg", "Mean")
file <- tempfile(fileext = ".csv")
safe_pivot_write_csv(res, file)
read.csv(file, check.names = FALSE)
#>   cyl     3      4    5
#> 1   4 21.50 26.925 28.2
#> 2   6 19.75 19.750 19.7
#> 3   8 15.05     NA 15.4
```
