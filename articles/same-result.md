# R and the browser give the same result

A table that someone explored on screen is only worth reporting if R
gives the same numbers. This article says how safePivot takes care of
that, how it is tested, and where the limits are.

## One decision, one place

R classifies every column once: which values are missing, which are
numbers, which groups there are and in which order. R computes with the
answers, and the browser gets the same answers with the data. It never
has to guess.

| Value                                           | Missing? | Number? |
|-------------------------------------------------|----------|---------|
| `NA`, `NaN`, blank text                         | yes      | no      |
| the texts `NA`, `NaN`, `null`, `undefined`, `-` | yes      | no      |
| text equal to `missing_label`                   | yes      | no      |
| `Inf`, `-Inf`                                   | no       | no      |
| finite number, `TRUE` (1), `FALSE` (0)          | no       | yes     |
| text or factor label that holds a number        | no       | yes     |
| other text, dates, date-times                   | no       | no      |

A factor counts by its labels, not by its hidden level codes:

``` r

d <- data.frame(plot = "a", dose = factor(c(10, 20, 40)))
safe_pivot_compute(d, "plot", vals = "dose", aggregator = "Mean")$wide
#>   plot   .value
#> 1    a 23.33333
```

Zero is exactly 0. Nothing is rounded to zero, so results do not depend
on the unit:

``` r

grams <- data.frame(plot = "a", mass = c(1, 3))
tonnes <- transform(grams, mass = mass / 1e6)
safe_pivot_compute(grams, "plot", vals = "mass", aggregator = "CV %")$wide
#>   plot   .value
#> 1    a 70.71068
safe_pivot_compute(tonnes, "plot", vals = "mass", aggregator = "CV %")$wide
#>   plot   .value
#> 1    a 70.71068
```

## How it is tested

The tests show the real widget in a real browser (headless Chromium),
choose each aggregator as a user would, and compare every cell, every
total and the order of rows and columns with
[`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md).
They do so for all 42 aggregators, on

- ordinary data, also multiplied by 1e-9 and 1e9, and in another order;
- difficult data: factors of numbers, cells with only missing values,
  `Inf`, dates, tiny numbers, texts that contain the separator, missing
  categories;
- random mixtures of all of these.

Filters and the sort arrows are tested in the same way, and the numeric
summaries are compared with base R
([`mean()`](https://rdrr.io/r/base/mean.html),
[`median()`](https://rdrr.io/r/stats/median.html),
[`sd()`](https://rdrr.io/r/stats/sd.html), `quantile(type = 7)`).

## Limits

- The browser receives numbers with 15 significant digits, and R
  computes with the same. Whole numbers above 1e15 may lose their last
  digits.
- Values agree up to rounding error (a relative difference of 1e-9 in
  the tests).
- A mean or sum that is only the rounding error of numbers that cancel,
  such as `0.1 + 0.2 - 0.3`, counts as zero when something is divided by
  it.
- A missing group is called `null` on screen and is `NA` in R, for
  numbers and logical values. The screen writes `true`, R `TRUE`.
- Sorting by value after choosing `List unique values` may give another
  order in R; all other aggregators keep the order of the screen.
- The screen rounds to `numeric_digits`; R results are not rounded.
