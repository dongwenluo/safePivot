# Write a pivot result to RDS or RData

Write a pivot result to RDS or RData

## Usage

``` r
safe_pivot_write_rds(pivot_result, file)

safe_pivot_write_rdata(pivot_result, file, object_name = "pivot_result")
```

## Arguments

- pivot_result:

  A result of
  [`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md)
  or
  [`safe_pivot_compute_from_config()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute_from_config.md).

- file:

  Output file path.

- object_name:

  Name of the object saved inside the `.RData` file.

## Value

Invisibly returns `file`.

## Examples

``` r
res <- safe_pivot_compute(iris, "Species", vals = "Sepal.Length", aggregator = "Mean")
file <- tempfile(fileext = ".rds")
safe_pivot_write_rds(res, file)
readRDS(file)$wide
#>      Species .value
#> 1     setosa  5.006
#> 2 versicolor  5.936
#> 3  virginica  6.588
```
