final <- sw_parse_recap(fixture("recap-final"))
playoff <- sw_parse_recap(fixture("recap-playoff-ot"))
scheduled <- sw_parse_recap(fixture("recap-scheduled"))

test_that("slotwork_recap() requests the right game", {
  out <- with_response(fixture_response("recap-final"), slotwork_recap(330))
  expect_equal(out$requests[[1]]$url, "https://slotwork.com/api/games/330/recap")
  expect_s3_class(out$value, "slotwork_recap")
  expect_equal(out$value, final)
})

test_that("game describes the game in one row", {
  expect_equal(nrow(final$game), 1)
  expect_equal(final$game$game_id, 330L)
  expect_equal(final$game$status, "final")
  expect_equal(final$game$final_label, "Final")
  expect_equal(final$game$start_time, as.POSIXct("2026-12-10", tz = "UTC"))
  expect_equal(final$game$season_label, "2026-27")
  expect_equal(nchar(final$game$content_hash), 64)

  expect_true(playoff$game$season_playoff)
  expect_equal(playoff$game$final_label, "Final 4OT")
})

test_that("teams has a row per side", {
  expect_equal(final$teams$side, c("home", "away"))
  expect_equal(final$teams$abbreviation, c("BOS", "OTT"))
  expect_equal(final$teams$score, c(4L, 2L))
  expect_equal(final$teams$xg, c(2.2124, 2.4344))
})

test_that("periods are long and add up to the team totals", {
  for (recap in list(final, playoff)) {
    expect_equal(nrow(recap$periods), 2 * max(recap$periods$period))
    totals <- recap$periods |>
      dplyr::summarise(
        score = sum(goals), shots = sum(shots), xg = sum(xg), .by = "team_id"
      )
    expect_equal(
      totals,
      dplyr::select(recap$teams, "team_id", "score", "shots", "xg"),
      tolerance = 1e-3
    )
  }
})

test_that("goals identify the scorer and assists", {
  expect_equal(nrow(final$goals), 6)
  goal <- final$goals[1, ]
  expect_equal(goal$elapsed, "18:06")
  expect_equal(goal$scorer_name, "Sarah Wozniewicz")
  expect_equal(goal$assists[[1]]$name, c("Rebecca Leslie", "Jocelyne Larocque"))
  expect_false(goal$power_play)
})

test_that("penalties allow for bench minors and unknown drawers", {
  expect_true(is.na(final$penalties$drawn_by_name[1]))
  expect_equal(final$penalties$drawn_by_name[2], "Vita Poniatovskaia")

  bench <- dplyr::filter(playoff$penalties, infraction == "Too Many Players")
  expect_equal(nrow(bench), 1)
  expect_true(is.na(bench$player_id))
})

test_that("player tables are parsed", {
  expect_equal(final$goalies$player_name, c("Aerin Frankel", "Gwyneth Philips"))
  expect_equal(final$goalies$saves, c(25L, 24L))
  expect_equal(final$stars$rank, 1:3)
  expect_equal(final$skaters$p[1], 4L)
  expect_equal(final$shots$x[1], 126)
  expect_equal(final$win_chance$home[1], 0.5688)
  expect_equal(nrow(final$lines$players[[1]]), 3)
  expect_equal(final$officials$role[1], "referee")
})

test_that("a scheduled game has empty tables with the same columns", {
  expect_equal(scheduled$game$status, "scheduled")
  expect_true(is.na(scheduled$game$final_label))
  expect_equal(scheduled$teams$score, c(NA_integer_, NA_integer_))

  for (table in names(sw_cols_recap)) {
    expect_equal(nrow(scheduled[[table]]), 0)
    expect_named(scheduled[[table]], names(final[[table]]))
  }
})

test_that("every table can be row-bound across games", {
  for (table in names(purrr::keep(unclass(final), is.data.frame))) {
    bound <- purrr::list_rbind(purrr::map(list(final, playoff, scheduled), table))
    expect_true("game_id" %in% names(bound))
    expect_equal(nrow(bound), nrow(final[[table]]) + nrow(playoff[[table]]) + nrow(scheduled[[table]]))
  }
})

test_that("live state is always present in the list", {
  live <- c("live", "strength", "penalty_box", "on_ice")
  expect_true(all(live %in% names(final)))
})

test_that("printing summarises the game and credits SlotWork", {
  expect_snapshot(final)
  expect_output(print(scheduled), "Boston Fleet - (scheduled)", fixed = TRUE)
})

test_that("shooter_strength agrees with the goals table", {
  recap <- sw_parse_recap(fixture("recap-strength"))
  shots <- dplyr::inner_join(
    dplyr::filter(recap$shots, is_goal),
    dplyr::select(recap$goals, "team_id", "seconds_elapsed", goal_strength = "strength"),
    by = c("team_id", "seconds_elapsed")
  )
  expect_true("PP" %in% shots$goal_strength)
  expect_equal(shots$shooter_strength, shots$goal_strength)
  # The API's own column is left alone, and does not agree.
  expect_false(identical(shots$strength, shots$goal_strength))
})

test_that("shooter_strength only swaps PP and SH for the away team", {
  teams <- tibble::tibble(side = c("home", "away"), team_id = 1:2)
  shots <- tibble::tibble(
    team_id = c(1L, 1L, 2L, 2L, 2L, 2L, 2L, 9L),
    strength = c("PP", "SH", "PP", "SH", "EV", "EN", NA, "PP")
  )
  out <- sw_add_shooter_strength(shots, teams)
  expect_equal(out$shooter_strength, c("PP", "SH", "SH", "PP", "EV", "EN", NA, NA))
  expect_equal(out$strength, shots$strength)
})
