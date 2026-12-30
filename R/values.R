# ============================================================
# values.R
# The one definition of missing, numeric, zero, key and order.
#
# safe_pivot_column() classifies a data column once. The R engine groups and
# summarises with the result, and safe_pivot_encode_column() sends the same
# result to the browser, so the two sides cannot disagree.
# ============================================================

`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}

# Text that means "missing", besides NA, NaN and blank text.
safe_pivot_missing_aliases <- c("NA", "NaN", "null", "undefined", "-")

# Numbers in the arithmetic sense. Dates and date-times are not.
safe_pivot_is_number <- function(x) {
  (is.numeric(x) || inherits(x, "difftime")) && !is.factor(x)
}

# Numbers are compared at 15 significant digits: what the browser receives,
# and enough to make 0.1 + 0.2 equal to 0.3.
safe_pivot_digits15 <- function(x) {
  sprintf("%.15g", x)
}

# A number written as the browser writes it: 100000 (not 1e+05), 1e-7.
safe_pivot_number_text <- function(x, digits15 = safe_pivot_digits15(x)) {
  out <- digits15
  exponent <- grepl("e", out, fixed = TRUE)
  fixed <- exponent & is.finite(x) & abs(x) >= 1e-6 & abs(x) < 1e21
  out[fixed] <- vapply(x[fixed], format, "", digits = 15, scientific = FALSE, trim = TRUE)
  small <- exponent & !fixed
  out[small] <- sub("e([+-])0+", "e\\1", out[small])
  out[is.na(x)] <- NA_character_
  out
}

# Text of any column that does not hold numbers.
safe_pivot_text <- function(x) {
  out <- if (is.list(x)) {
    vapply(x, function(v) {
      v <- as.character(unlist(v))
      if (length(v) == 0 || all(is.na(v))) NA_character_ else paste(v, collapse = ", ")
    }, "", USE.NAMES = FALSE)
  } else if (is.logical(x)) {
    tolower(as.character(x))
  } else {
    as.character(x)
  }
  enc2utf8(out)
}

# Order of text: numbers first, then text with the digits in it read as
# numbers (a1, a2, a10). Does not depend on the locale.
safe_pivot_natural_order <- function(x) {
  number <- suppressWarnings(as.numeric(x))
  number[!is.finite(number)] <- NA
  padded <- x
  runs <- regmatches(x, gregexpr("[0-9]+", x))
  width <- max(0L, nchar(unlist(runs)))
  if (width > 1L) {
    zeros <- strrep("0", width - 1L)
    padded <- gsub("([0-9]+)", paste0(zeros, "\\1"), padded)
    padded <- gsub(paste0("0*([0-9]{", width, "})(?![0-9])"), "\\1", padded, perl = TRUE)
  }
  order(is.na(number), number, padded, x, method = "radix")
}

# Classify a column. Returns a list with
#   code     group of each record (index into `label`), NA for the NA group
#   label    text of each group, in display order
#   number   number of each record, NA when it is not a finite number
#   missing  is the record missing as a value?
#   show     the groups as they appear in an R result, in the same order
#   is_number, is_date
safe_pivot_column <- function(x, missing_label = "(Missing)", show_missing_category = TRUE,
                              respect_factor_order = TRUE) {
  if (safe_pivot_is_number(x)) {
    v <- as.numeric(x) + 0 # + 0 turns -0 into 0
    distinct <- unique(v[!is.na(v)])
    text <- safe_pivot_digits15(distinct)
    keys <- unique(text)
    keys <- keys[order(as.numeric(keys))]
    size <- as.numeric(keys)
    code <- match(text, keys)[match(v, distinct)]

    return(list(
      code = code,
      label = safe_pivot_number_text(size, keys),
      number = ifelse(is.finite(size), size, NA_real_)[code],
      missing = is.na(v),
      show = x[match(seq_along(keys), code)],
      is_number = TRUE,
      is_date = FALSE
    ))
  }

  missing_label <- enc2utf8(as.character(missing_label)[[1]])

  # Work on the distinct texts only.
  if (is.factor(x)) {
    distinct <- enc2utf8(levels(x))
    from <- as.integer(x)
  } else {
    text <- safe_pivot_text(x)
    distinct <- unique(text[!is.na(text)])
    from <- match(text, distinct)
  }
  key <- distinct
  as_category <- isTRUE(show_missing_category) && !is.logical(x)

  if (as_category) {
    key[!nzchar(trimws(key))] <- NA
  } else {
    # In the browser NA and the text "null" are the same key.
    key[key == "null"] <- NA
  }

  key_of_record <- key[from]
  label <- unique(key[!is.na(key)])
  if (as_category && anyNA(key_of_record)) {
    key_of_record[is.na(key_of_record)] <- missing_label
    label <- unique(c(label, missing_label))
  }
  if (!is.factor(x) || !isTRUE(respect_factor_order)) {
    label <- label[safe_pivot_natural_order(label)]
  }
  code <- match(key_of_record, label)

  trimmed <- trimws(label)
  label_missing <- !nzchar(trimmed) | trimmed %in% safe_pivot_missing_aliases |
    trimmed == trimws(missing_label)
  number <- suppressWarnings(as.numeric(label))
  if (is.logical(x)) number <- as.numeric(label == "true")
  number[label_missing | !is.finite(number)] <- NA

  show <- if (as_category) {
    if (is.factor(x)) factor(label, levels = label, ordered = is.ordered(x)) else label
  } else {
    x[match(seq_along(label), code)]
  }

  list(
    code = code,
    label = label,
    number = number[code],
    missing = is.na(code) | label_missing[code],
    show = show,
    is_number = FALSE,
    is_date = inherits(x, c("Date", "POSIXt"))
  )
}

# The column as the browser needs it (read by values.js). Vectors are wrapped
# in I() so that a single value is still sent as an array.
safe_pivot_encode_column <- function(x, ...) {
  col <- safe_pivot_column(x, ...)

  if (col$is_number) {
    v <- as.numeric(x) + 0
    infinite <- which(is.infinite(v))
    out <- list(type = "number", values = I(col$number))
    if (length(infinite)) {
      out$infinite <- list(at = I(infinite - 1L), text = I(safe_pivot_number_text(v[infinite])))
    }
    return(out)
  }

  first <- match(seq_along(col$label), col$code)
  number <- col$number[first]
  out <- list(
    type = "text",
    codes = I(col$code - 1L),
    levels = I(col$label),
    missing = I(which(col$missing[first]) - 1L)
  )
  if (!all(is.na(number))) out$numbers <- I(number)
  out
}

# A plain data frame with unique names and only vector columns.
safe_pivot_as_data <- function(data) {
  if (!is.data.frame(data)) {
    stop("`data` must be a data frame.", call. = FALSE)
  }
  data <- as.data.frame(data)

  if (anyDuplicated(names(data))) {
    twice <- unique(names(data)[duplicated(names(data))])
    warning("Duplicated column name(s), only the first is used: ",
            paste(twice, collapse = ", "), call. = FALSE)
    data <- data[!duplicated(names(data))]
  }

  for (nm in names(data)) {
    x <- data[[nm]]
    if (is.data.frame(x) || (length(dim(x)) > 1 && ncol(x) != 1)) {
      stop("Column '", nm, "' holds a table, not a vector.", call. = FALSE)
    }
    if (length(dim(x))) data[[nm]] <- as.vector(x)
    if (inherits(x, "POSIXlt")) data[[nm]] <- as.POSIXct(x)
  }
  data
}
