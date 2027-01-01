# Turn a Date, date-time or "YYYY-MM-DD" string into the format the API expects.
sw_check_date <- function(x, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  if (is.null(x)) {
    return(NULL)
  }

  if (length(x) == 1 && !is.na(x)) {
    if (inherits(x, "POSIXt")) {
      return(format(x, "%Y-%m-%d", tz = "UTC"))
    }
    if (inherits(x, "Date")) {
      return(format(x, "%Y-%m-%d"))
    }
    if (is.character(x) && grepl("^\\d{4}-\\d{2}-\\d{2}$", x) &&
        !is.na(as.Date(x, format = "%Y-%m-%d"))) {
      return(x)
    }
  }

  cli::cli_abort(
    "{.arg {arg}} must be a single date or a {.val YYYY-MM-DD} string.",
    call = call
  )
}

sw_check_game_id <- function(x, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  ok <- length(x) == 1 && !is.na(x) &&
    (is.numeric(x) || is.character(x)) &&
    grepl("^[0-9]+$", format(x, scientific = FALSE, trim = TRUE))

  if (!ok) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a single whole number.",
        i = "Find game ids with {.fn slotwork_games}."
      ),
      call = call
    )
  }

  format(x, scientific = FALSE, trim = TRUE)
}
