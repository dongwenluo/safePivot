# Aggregators

The values that `aggregator` accepts in
[`safePivot()`](https://dongwenluo.github.io/safePivot/reference/safePivot.md)
and
[`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md),
and the choices in the widget. The browser and R read the same list.

## List

|  |  |
|----|----|
| Aggregator | Value of a cell |
| `"Count"` | Number of records |
| `"Count unique"` | Number of different non-missing values |
| `"List unique values"` | The different non-missing values, in order |
| `"N non-missing"` | Number of non-missing values |
| `"N missing"` | Number of missing values |
| `"Non-missing % within Cell"` | Number of non-missing values in the cell, as % of the records of the cell |
| `"Non-missing % of Row"` | Number of non-missing values in the cell, as % of the records of the row |
| `"Non-missing % of Column"` | Number of non-missing values in the cell, as % of the records of the column |
| `"Non-missing % of Total"` | Number of non-missing values in the cell, as % of the records of the table |
| `"Missing % within Cell"` | Number of missing values in the cell, as % of the records of the cell |
| `"Missing % of Row"` | Number of missing values in the cell, as % of the records of the row |
| `"Missing % of Column"` | Number of missing values in the cell, as % of the records of the column |
| `"Missing % of Total"` | Number of missing values in the cell, as % of the records of the table |
| `"N zero"` | Number of values equal to 0 |
| `"N non-zero"` | Number of numbers other than 0 |
| `"Zero % within Cell"` | Number of values equal to 0 in the cell, as % of the numbers of the cell |
| `"Zero % of Row"` | Number of values equal to 0 in the cell, as % of the numbers of the row |
| `"Zero % of Column"` | Number of values equal to 0 in the cell, as % of the numbers of the column |
| `"Zero % of Total"` | Number of values equal to 0 in the cell, as % of the numbers of the table |
| `"Non-zero % within Cell"` | Number of numbers other than 0 in the cell, as % of the numbers of the cell |
| `"Non-zero % of Row"` | Number of numbers other than 0 in the cell, as % of the numbers of the row |
| `"Non-zero % of Column"` | Number of numbers other than 0 in the cell, as % of the numbers of the column |
| `"Non-zero % of Total"` | Number of numbers other than 0 in the cell, as % of the numbers of the table |
| `"Mean"` | Mean |
| `"Median"` | Median |
| `"Sum"` | Sum |
| `"Sum as Fraction of Total"` | Sum of the cell as % of the sum of the table |
| `"Sum as Fraction of Rows"` | Sum of the cell as % of the sum of the row |
| `"Sum as Fraction of Columns"` | Sum of the cell as % of the sum of the column |
| `"Count as Fraction of Total"` | Records of the cell as % of the records of the table |
| `"Count as Fraction of Rows"` | Records of the cell as % of the records of the row |
| `"Count as Fraction of Columns"` | Records of the cell as % of the records of the column |
| `"Min"` | Smallest number |
| `"Max"` | Largest number |
| `"Range"` | Largest minus smallest number |
| `"Variance"` | Variance (divided by n - 1) |
| `"SD"` | Standard deviation |
| `"SE"` | Standard error of the mean: SD / sqrt(n) |
| `"CV %"` | Coefficient of variation: 100 \* SD / mean; empty when the mean is 0 |
| `"Q1"` | First quartile ([`quantile()`](https://rdrr.io/r/stats/quantile.html) type 7) |
| `"Q3"` | Third quartile ([`quantile()`](https://rdrr.io/r/stats/quantile.html) type 7) |
| `"IQR"` | Q3 - Q1 |

## Rules

- Percentages and fractions run from 0 to 100 in R results.

- A cell without numbers has no summary, no percentage of zeros and no
  fraction of a sum: it is empty (`NA`), never 0. Counts can be 0.

- Variance, SD, SE and CV % need two numbers or more.

- `"Missing %"` and `"Non-missing %"` are older names of the percentages
  within a cell and are still accepted.

What counts as missing, a number and zero is defined in
[`safe_pivot_compute()`](https://dongwenluo.github.io/safePivot/reference/safe_pivot_compute.md).
