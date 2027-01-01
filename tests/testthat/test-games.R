test_that("slotwork_games() sends dates and returns one row per game", {
  out <- with_response(
    fixture_response("games"),
    slotwork_games("2026-04-01", as.Date("2026-04-07"))
  )

  expect_equal(
    out$requests[[1]]$url,
    "https://slotwork.com/api/games?date_from=2026-04-01&date_to=2026-04-07"
  )

  games <- out$value
  expect_s3_class(games, "tbl_df")
  expect_equal(nrow(games), 3)
  expect_equal(games$game_id[1:2], c(95L, 94L))
  expect_equal(games$start_time[1], as.POSIXct("2026-04-01 23:00", tz = "UTC"))
  expect_equal(games$status[1:2], c("Final OT", "Final"))
  expect_equal(games$home_score, c(4L, 3L, NA))
  expect_equal(games$broadcasters[[2]]$name, c("RDS", "TSN"))
  expect_true("home_win_pct" %in% names(games))
})

test_that("slotwork_games() keeps its columns when there are no games", {
  games <- with_response(json_response("[]"), slotwork_games())$value
  expect_equal(nrow(games), 0)
  expect_true(all(c("game_id", "start_time", "home_score") %in% names(games)))
  expect_s3_class(games$start_time, "POSIXct")
})

test_that("slotwork_live_games() handles no games in progress", {
  out <- with_response(json_response("[]"), slotwork_live_games())
  expect_equal(out$requests[[1]]$url, "https://slotwork.com/api/stats/live-games")
  expect_s3_class(out$value, "tbl_df")
  expect_equal(nrow(out$value), 0)
})

test_that("slotwork_live_games() passes through whatever fields are sent", {
  # Made-up field names: no real live response was available to copy.
  body <- '[{"id":1,"text":"11:53 2nd","home":{"score":1}},{"id":2,"text":null,"home":{"score":0}}]'
  live <- with_response(json_response(body), slotwork_live_games())$value
  expect_equal(
    live,
    tibble::tibble(id = 1:2, text = c("11:53 2nd", NA), home_score = 1:0)
  )
})
