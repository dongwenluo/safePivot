# How ordinary-0.2.0.rds was made: R results of safePivot 0.2.0 (98cd033) on
# ordinary data, kept to prove that later engines give the same numbers.
# Run with safePivot 0.2.0 installed, from this folder.
library(safePivot)
Sys.setlocale("LC_COLLATE", "C")

set.seed(20)
n <- 400
ordinary <- data.frame(
  f = factor(sample(c("low", "mid", "high"), n, TRUE), levels = c("low", "mid", "high")),
  t = sample(c("x", "y", NA), n, TRUE),
  k = sample(c(4, 6, 8), n, TRUE),
  y = sample(c(NA, 0, 0, round(rnorm(30, 5, 3), 2)), n, TRUE),
  s = sample(c("red", "green", "blue", NA), n, TRUE)
)
# First records in level order: 0.2.0 ordered wide columns by first appearance.
ordinary <- ordinary[order(ordinary$f, ordinary$t, ordinary$k), ]

layouts <- list(
  list(rows = "f"), list(cols = "t"), list(rows = "f", cols = "t"),
  list(rows = c("f", "k"), cols = "t"), list(rows = "t", cols = c("k", "f")), list()
)
aggs <- vapply(safePivot(ordinary)$x$aggregator_info, `[[`, "", "name")
results <- lapply(layouts, function(l) {
  sapply(aggs, function(a) {
    # Lists of numbers were sorted as text in 0.2.0, so list a text variable.
    r <- safe_pivot_compute(ordinary, rows = l$rows, cols = l$cols,
                            vals = if (a == "List unique values") "s" else "y", aggregator = a)
    list(long = as.data.frame(r$long), wide = as.data.frame(r$wide))
  }, simplify = FALSE)
})
saveRDS(list(data = ordinary, layouts = layouts, results = results),
        "ordinary-0.2.0.rds", version = 2, compress = "xz")
