#' Get the PWHL schedule
#'
#' Retrieves scheduled and completed games. With no dates, every game SlotWork
#' has is returned.
#'
#' Times and dates are in UTC. An evening game in North America usually falls on
#' the *next* day in UTC, so widen the range by a day if you are thinking in
#' local dates, then filter on `start_time` after converting it with
#' [format()] or `lubridate::with_tz()`.
#'
#' @param date_from,date_to First and last day to include, as a [Date] or a
#'   `"YYYY-MM-DD"` string. Both are optional and inclusive.
#'
#' @return A tibble with one row per game, earliest first. Columns are described
#'   below. Team names are not included: join on the `teams` table of a
#'   [slotwork_recap()].
#'
#' @section Variables:
#' **The game**
#'
#' * `game_id` (integer): SlotWork's game id. Pass this to [slotwork_recap()].
#' * `pwhl_game_id` (integer): the league's game id.
#' * `season_id` (integer): SlotWork's season id. The playoffs are a separate
#'   season from the regular season before them.
#' * `start_time` (date-time): scheduled start, in UTC. When `status` is `"TBD"`
#'   only the date is meaningful.
#' * `status` (character): once played, `"Final"`, `"Final OT"`, `"Final OT2"`
#'   and so on, or `"Final SO"`. Before that, the start time in Eastern time, such
#'   as `"7:00 pm EST"`, or `"TBD"`. Use `is.na(home_score)` or
#'   `startsWith(status, "Final")` to tell them apart.
#' * `home_team_id`, `away_team_id` (integer): SlotWork's team ids.
#' * `home_score`, `away_score` (integer): goals, with one extra for the winner of
#'   a shootout. `NA` until the game is played.
#' * `venue_id` (integer): SlotWork's venue id.
#' * `venue` (character): arena and city, as `"Arena | City"`. Use
#'   `tidyr::separate_wider_delim()` to split them.
#' * `pwhl_season_id` (integer): the league's season id. It often differs from
#'   `season_id`.
#'
#' **Broadcasts and video**
#'
#' * `broadcasters` (list): a tibble per game with the columns `name` (such as
#'   `"TSN"`), `kind` (`"video"` or `"webcast"`) and `lang` (`"en"` or `"fr"`). It
#'   has no rows and no columns when none are listed.
#' * `youtube_url` (character): the league's video of the game, or `NA`.
#' * `video_type` (character): `"full"` or `"condensed"`, or `NA` without a video.
#' * `has_video` (logical): SlotWork's own flag, whose exact meaning is not
#'   documented. It is `FALSE` for recent games that do have a video, so use
#'   `!is.na(youtube_url)` instead.
#'
#' **Expected goals**
#'
#' These are `NA` until the game is played.
#'
#' * `home_xg`, `away_xg` (number): expected goals, rounded to two decimals.
#'   [slotwork_recap()] has four.
#' * `home_xg_goals`, `away_xg_goals` (integer): the goals to compare with expected
#'   goals. They leave out goals that have no expected goals, namely empty-net and
#'   shootout goals, so they can be lower than the score.
#'
#' **Pre-game prediction**
#'
#' SlotWork's forecast, made from games before this one and kept after it is
#' played.
#'
#' * `home_win_pct`, `away_win_pct` (number): chance of winning, from 0 to 100,
#'   however the game is decided. They add up to 100.
#' * `overtime_pct` (number): chance that the game goes to overtime, from 0 to 100.
#'   This overlaps with the two above; do not add it to them.
#' * `prediction_basis` (character): how much data was behind the forecast.
#'   `"no_games_yet"`: neither team had played that season. `"early_season"`: the
#'   teams were rated close to average because they had played few games.
#'   `"this_season"`: based on the season's games.
#' * `prediction_basis_note` (character): the same as a sentence.
#'
#' Expected goals and predictions are SlotWork's estimates, not official league
#' statistics. See its [methodology](https://slotwork.com/methodology/).
#'
#' @seealso [slotwork_recap_variables] for the variables in a game recap.
#' @export
#' @examplesIf interactive()
#' slotwork_games("2026-04-01", "2026-04-07")
slotwork_games <- function(date_from = NULL, date_to = NULL) {
  date_from <- sw_check_date(date_from)
  date_to <- sw_check_date(date_to)

  # ISO dates sort correctly as strings.
  if (!is.null(date_from) && !is.null(date_to) && date_from > date_to) {
    cli::cli_abort("{.arg date_from} must not be after {.arg date_to}.")
  }

  sw_get("games", .query = list(date_from = date_from, date_to = date_to)) |>
    sw_parse_games()
}

#' Get games in progress
#'
#' Retrieves the games being played right now. This endpoint is never cached.
#'
#' @return A tibble with one row per live game, including the league's status
#'   text and the score. When nothing is being played the tibble has no rows and
#'   no columns, so check `nrow()` before using it.
#'
#'   The individual columns are not described here because the package has not yet
#'   been checked against a game in progress. It returns every field the API sends,
#'   under the API's own names.
#' @export
#' @examplesIf interactive()
#' slotwork_live_games()
slotwork_live_games <- function() {
  sw_get("stats", "live-games") |>
    sw_tibble()
}

sw_parse_games <- function(json) {
  sw_tibble(json, sw_cols_games) |>
    dplyr::rename(game_id = "id", start_time = "date")
}

sw_cols_games <- c(
  id = "int",
  pwhl_game_id = "int",
  season_id = "int",
  date = "dttm",
  status = "chr",
  home_team_id = "int",
  away_team_id = "int",
  home_score = "int",
  away_score = "int",
  venue_id = "int",
  venue = "chr",
  broadcasters = "list"
)
