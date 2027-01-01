test_that("requests use the documented base URL and identify the package", {
  req <- sw_request("games", "330", "recap")
  expect_equal(req$url, "https://slotwork.com/api/games/330/recap")
  expect_match(req$options$useragent, "^slotworkR/")
})

test_that("NULL query parameters are dropped", {
  req <- sw_request("games", .query = list(date_from = "2026-04-01", date_to = NULL))
  expect_equal(req$url, "https://slotwork.com/api/games?date_from=2026-04-01")
})

test_that("options override the base URL and cache directory", {
  dir <- withr::local_tempdir()
  withr::local_options(
    slotworkR.base_url = "http://localhost/api",
    slotworkR.cache_dir = dir
  )
  expect_equal(sw_request("games")$url, "http://localhost/api/games")
  expect_equal(sw_cache_dir(), dir)
})

test_that("API error messages are shown to the user", {
  resp <- json_response('{"detail":"Game not found"}', 404L)
  expect_error(
    with_response(resp, slotwork_recap(99999999)),
    "Game not found",
    class = "httr2_http_404"
  )
})

test_that("error bodies without a simple message do not hide the HTTP error", {
  validation <- json_response('{"detail":[{"msg":"bad"}]}', 422L)
  expect_error(with_response(validation, slotwork_games()), class = "httr2_http_422")

  html <- httr2::response(403L, headers = "Content-Type: text/html", body = charToRaw("<p>"))
  expect_error(with_response(html, slotwork_games()), class = "httr2_http_403")
})

test_that("slotwork_clear_cache() only removes cached responses", {
  dir <- withr::local_tempdir()
  withr::local_options(slotworkR.cache_dir = dir)
  hash <- strrep("a1", 16)
  file.create(file.path(dir, c(paste0(hash, c(".rds", ".body")), "mine.rds", "notes.txt")))

  expect_equal(slotwork_clear_cache(), dir)
  expect_setequal(list.files(dir), c("mine.rds", "notes.txt"))
})
