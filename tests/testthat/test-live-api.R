# Checks the real API. Off by default so that ordinary test runs, CI and CRAN
# never depend on slotwork.com. Enable with SLOTWORKR_LIVE_TESTS=true.
skip_if_not(
  identical(Sys.getenv("SLOTWORKR_LIVE_TESTS"), "true"),
  "Live API tests are not enabled"
)

test_that("the API still returns the fields the package expects", {
  games <- slotwork_games("2026-04-01", "2026-04-07")
  expect_gt(nrow(games), 0)
  expect_false(anyNA(games$game_id))
  expect_false(anyNA(games$start_time))

  recap <- slotwork_recap(330)
  expect_equal(recap$game$status, "final")
  expect_equal(sum(recap$teams$score), nrow(recap$goals))
  expect_gt(nrow(recap$skaters), 0)

  expect_s3_class(slotwork_live_games(), "tbl_df")
})

test_that("responses are cached", {
  dir <- withr::local_tempdir()
  withr::local_options(slotworkR.cache_dir = dir)
  slotwork_games("2026-04-01", "2026-04-02")
  expect_length(list.files(dir, pattern = "\\.rds$"), 1)
  slotwork_clear_cache()
  expect_length(list.files(dir), 0)
})
