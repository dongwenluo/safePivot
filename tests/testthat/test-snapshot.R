# The engine was rewritten in 0.3.0. On ordinary data (numbers, factors, text,
# missing values, zeros) it must give what 0.2.0 gave; see fixtures/.

test_that("results on ordinary data equal those of 0.2.0", {
  old <- readRDS(test_path("fixtures", "ordinary-0.2.0.rds"))

  for (i in seq_along(old$layouts)) {
    l <- old$layouts[[i]]
    for (agg in names(old$results[[i]])) {
      res <- safe_pivot_compute(old$data, rows = l$rows, cols = l$cols,
                                vals = if (agg == "List unique values") "s" else "y",
                                aggregator = agg)
      lab <- paste(agg, "layout", i)
      expect_equal(as.data.frame(res$long), old$results[[i]][[agg]]$long, tolerance = 1e-12, info = lab)
      expect_equal(as.data.frame(res$wide), old$results[[i]][[agg]]$wide, tolerance = 1e-12, info = lab)
    }
  }
})
