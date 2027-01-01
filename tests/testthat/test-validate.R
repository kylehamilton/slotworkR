test_that("dates are accepted in several forms", {
  expect_null(sw_check_date(NULL))
  expect_equal(sw_check_date("2026-04-01"), "2026-04-01")
  expect_equal(sw_check_date(as.Date("2026-04-01")), "2026-04-01")
  # Converted to the UTC day, which is what the API filters on.
  evening <- as.POSIXct("2026-04-01 21:30", tz = "America/Toronto")
  expect_equal(sw_check_date(evening), "2026-04-02")
})

test_that("bad dates are rejected before a request is made", {
  expect_error(slotwork_games("April 1"), "date_from")
  expect_error(slotwork_games(date_to = "2026-02-30"), "date_to")
  expect_error(slotwork_games(NA), "date_from")
  expect_error(slotwork_games(c("2026-04-01", "2026-04-02")), "date_from")
  expect_error(slotwork_games(20260401), "date_from")
  expect_error(slotwork_games("2026-04-02", "2026-04-01"), "must not be after")
})

test_that("game ids must be single whole numbers", {
  expect_equal(sw_check_game_id(330), "330")
  expect_equal(sw_check_game_id(330L), "330")
  expect_equal(sw_check_game_id("330"), "330")
  expect_equal(sw_check_game_id(1e5), "100000")

  for (bad in list(NULL, NA, 1.5, -1, c(1, 2), "abc", "1/../2", TRUE, "")) {
    expect_error(slotwork_recap(bad), "game_id")
  }
})
