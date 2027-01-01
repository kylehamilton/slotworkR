#' Build a request to the SlotWork API
#'
#' Adds the user agent, caching, throttling, retries and error handling that
#' every call to the API shares.
#'
#' @param ... Path components appended to the base URL.
#' @param .query Named list of query parameters. `NULL` entries are dropped.
#' @return An [httr2::request()].
#' @noRd
sw_request <- function(..., .query = list()) {
  httr2::request(sw_base_url()) |>
    httr2::req_url_path_append(...) |>
    httr2::req_url_query(!!!purrr::compact(.query)) |>
    httr2::req_user_agent(sw_user_agent()) |>
    httr2::req_headers(Accept = "application/json") |>
    httr2::req_timeout(30) |>
    httr2::req_throttle(rate = sw_rate(), realm = "slotwork") |>
    httr2::req_retry(max_tries = 3) |>
    httr2::req_cache(path = sw_cache_dir()) |>
    httr2::req_error(body = sw_error_body)
}

#' Perform a request and parse the JSON body into nested lists
#' @noRd
sw_get <- function(..., .query = list()) {
  sw_request(..., .query = .query) |>
    httr2::req_perform() |>
    httr2::resp_body_json(simplifyVector = FALSE)
}

sw_base_url <- function() {
  getOption("slotworkR.base_url", "https://slotwork.com/api")
}

sw_user_agent <- function() {
  paste0("slotworkR/", utils::packageVersion("slotworkR"), " (R package)")
}

# Requests per second.
sw_rate <- function() {
  getOption("slotworkR.rate", 2)
}

sw_cache_dir <- function() {
  getOption("slotworkR.cache_dir", file.path(tempdir(), "slotworkR"))
}

# Pull a human readable message out of an error response, if there is one.
sw_error_body <- function(resp) {
  body <- tryCatch(
    httr2::resp_body_json(resp, simplifyVector = FALSE),
    error = function(cnd) NULL
  )
  if (!is.list(body)) {
    return(NULL)
  }

  message <- body$detail %||% body$error %||% body$message
  if (rlang::is_string(message)) message else NULL
}

#' Clear cached API responses
#'
#' slotworkR keeps responses on disk and reuses them for as long as the API
#' says they are fresh. By default the cache lives in the session's temporary
#' directory, so it disappears when R closes. Set
#' `options(slotworkR.cache_dir = "some/path")` to keep it between sessions.
#'
#' @return The cache directory, invisibly.
#' @export
#' @examples
#' slotwork_clear_cache()
slotwork_clear_cache <- function() {
  dir <- sw_cache_dir()
  # httr2 names its files <hash>.rds and <hash>.body; leave anything else alone.
  files <- list.files(dir, pattern = "^[0-9a-f]{32}\\.(rds|body)$", full.names = TRUE)
  unlink(files)
  invisible(dir)
}
