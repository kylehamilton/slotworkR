fixture <- function(name) {
  jsonlite::read_json(test_path("fixtures", paste0(name, ".json")))
}

json_response <- function(body, status = 200L) {
  httr2::response(
    status_code = status,
    headers = list(`Content-Type` = "application/json"),
    body = charToRaw(body)
  )
}

fixture_response <- function(name) {
  path <- test_path("fixtures", paste0(name, ".json"))
  json_response(paste(readLines(path, warn = FALSE), collapse = "\n"))
}

# Evaluate `code` with every request answered by `resp`. Returns the requests
# that were made alongside the value, so tests can check URLs.
with_response <- function(resp, code) {
  seen <- list()
  value <- httr2::with_mocked_responses(
    function(req) {
      seen[[length(seen) + 1]] <<- req
      resp
    },
    code
  )
  list(value = value, requests = seen)
}
