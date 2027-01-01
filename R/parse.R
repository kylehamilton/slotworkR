#' Convert a list of records to a tibble
#'
#' Nested objects are flattened with a prefix (`player: {id, name}` becomes
#' `player_id`, `player_name`) and arrays of objects become list-columns of
#' tibbles.
#'
#' @param records List of named lists.
#' @param cols Named character vector giving the type of each known column, one
#'   of `"int"`, `"dbl"`, `"chr"`, `"lgl"`, `"dttm"` or `"list"`. Fields the API
#'   returns that are not listed are kept, after the known ones.
#' @noRd

# The API returns arrays of JSON objects. These helpers turn them into tibbles.

sw_tibble <- function(records, cols = character()) {
  records <- purrr::map(records %||% list(), sw_flatten)

  found <- purrr::map(records, names) |> purrr::list_c(ptype = character()) |> unique()
  extra <- setdiff(found, names(cols))

  known <- purrr::imap(cols, \(type, name) sw_column(records, name, type))
  unknown <- purrr::map(rlang::set_names(extra), \(name) sw_guess_column(purrr::map(records, name)))

  tibble::new_tibble(c(known, unknown), nrow = length(records))
}

# Drop nulls
sw_flatten <- function(record) {
  record <- purrr::discard(record, is.null)
  is_object <- purrr::map_lgl(record, \(x) is.list(x) &&
                                rlang::is_named(x))

  out <- purrr::imap(record, function(value, name) {
    if (is_object[[name]]) {
      value <- purrr::discard(value, is.null)
      rlang::set_names(value, paste0(name, "_", names(value)))
    } else {
      rlang::set_names(list(value), name)
    }
  })

  purrr::list_flatten(unname(out))
}

sw_column <- function(records, name, type) {
  switch(
    type,
    int = purrr::map_int(records, name, .default = NA),
    dbl = purrr::map_dbl(records, name, .default = NA),
    chr = purrr::map_chr(records, name, .default = NA),
    lgl = purrr::map_lgl(records, name, .default = NA),
    dttm = sw_datetime(purrr::map_chr(records, name, .default = NA)),
    list = purrr::map(records, \(x) sw_nested(x[[name]])),
    cli::cli_abort("Unknown column type {.val {type}}.", .internal = TRUE)
  )
}

sw_guess_column <- function(values) {
  is_scalar <- purrr::map_lgl(values, \(x) is.null(x) ||
                                (is.atomic(x) && length(x) == 1))
  if (!all(is_scalar)) {
    return(purrr::map(values, sw_nested))
  }

  values <- purrr::map(values, \(x) x %||% NA)
  tryCatch(
    purrr::list_simplify(values),
    error = function(cnd)
      values
  )
}

sw_nested <- function(x) {
  if (is.null(x) || (is.list(x) && length(x) == 0)) {
    return(tibble())
  }
  if (is.list(x) &&
      !rlang::is_named(x) && all(purrr::map_lgl(x, is.list))) {
    return(sw_tibble(x))
  }
  x
}

# "2026-04-01T23:00:00+00:00", "2026-12-10T00:00:00Z" -> POSIXct in UTC.
sw_datetime <- function(x) {
  x <- sub("\\.\\d+", "", x)
  x <- sub("Z$", "+0000", x)
  x <- sub("([+-]\\d{2}):(\\d{2})$", "\\1\\2", x)
  no_offset <- !is.na(x) & !grepl("[+-]\\d{4}$", x)
  x[no_offset] <- paste0(x[no_offset], "+0000")
  as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%S%z", tz = "UTC")
}
