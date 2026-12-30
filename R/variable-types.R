# ============================================================
# variable-types.R
# Data types shown as badges on the variables.
# ============================================================

safe_pivot_type_labels <- c(
  num = "numeric",
  int = "integer",
  chr = "character",
  fct = "factor",
  ord = "ordered factor",
  date = "Date",
  time = "date-time",
  lgl = "logical",
  list = "list",
  obj = "object"
)

safe_pivot_variable_type <- function(x) {
  if (inherits(x, "POSIXt")) return("time")
  if (inherits(x, "Date")) return("date")
  if (is.ordered(x)) return("ord")
  if (is.factor(x)) return("fct")
  if (is.logical(x)) return("lgl")
  if (is.integer(x)) return("int")
  if (is.numeric(x)) return("num")
  if (is.character(x)) return("chr")
  if (is.list(x)) return("list")
  "obj"
}

safe_pivot_variable_types <- function(data) {
  lapply(data, function(x) {
    type <- safe_pivot_variable_type(x)
    list(type = type, label = safe_pivot_type_labels[[type]])
  })
}
