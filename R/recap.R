#' Get everything about one game
#'
#' Retrieves a game recap and splits it into tidy tables.
#'
#' @section Times and expected goals:
#' Times are always time *into* the period, never time remaining: `elapsed` is
#' `"11:53"` for 11 minutes 53 seconds into the period, `period_seconds` is the
#' same in seconds, and `seconds_elapsed` counts from the start of the game.
#'
#' @section Watching a live game:
#' `recap$game$content_hash` changes only when a number changes. Live recaps are
#' cached for about 30 seconds, so there is no benefit in polling faster.
#'
#' @param game_id A single game id, from the `game_id` column of
#'   [slotwork_games()].
#'
#' @return A `slotwork_recap` object: a named list. Every tibble in it has a
#'   `game_id` column, so tables from several games can be row-bound. **Every
#'   variable is described in [slotwork_recap_variables].** The tables are:
#'
#'   * `game`: one row with the status (`"scheduled"`, `"live"` or `"final"`),
#'     final label, start time in UTC, venue, season, series and `content_hash`.
#'   * `teams`: one row per team with score, shots, expected goals, power play,
#'     faceoffs, hits, blocks and penalty minutes. `side` is `"home"` or
#'     `"away"`.
#'   * `periods`: goals, shots and expected goals, one row per period and side.
#'   * `goals`: one row per goal; `assists` is a list-column of tibbles.
#'   * `penalties`: one row per penalty. `player_id` is `NA` for bench penalties
#'     and the `drawn_by_` columns are `NA` when that is not known.
#'   * `skaters`, `goalies`: one row per player.
#'   * `stars`: the three stars.
#'   * `shots`: one row per shot on goal, with rink location and expected goals.
#'     Use `shooter_strength` for power-play and short-handed shots; `strength` is
#'     from the home team's point of view.
#'   * `win_chance`: the home team's chance of winning through the game.
#'   * `lines`: forward lines and defence pairs; `players` is a list-column of
#'     tibbles.
#'   * `goalie_changes`, `starting_goalies`, `officials`.
#'   * `live`, `strength`, `penalty_box`, `on_ice`: the state of a live game,
#'     exactly as the API returns it. Empty otherwise.
#'
#'   Before a game starts most tables have no rows, but keep their columns.
#' @seealso [slotwork_recap_variables] for a data dictionary.
#' @export
#' @examplesIf interactive()
#' recap <- slotwork_recap(330)
#' recap
#' recap$goals
#'
#' # Skater lines from several games
#' c(330, 360) |>
#'   purrr::map(slotwork_recap) |>
#'   purrr::map("skaters") |>
#'   purrr::list_rbind()
slotwork_recap <- function(game_id) {
  game_id <- sw_check_game_id(game_id)
  sw_get("games", game_id, "recap") |>
    sw_parse_recap()
}

sw_parse_recap <- function(json) {
  id <- as.integer(json$game_id)
  with_id <- function(table) {
    dplyr::bind_cols(tibble(game_id = rep(id, nrow(table))), table)
  }

  tables <- purrr::imap(
    sw_cols_recap,
    \(cols, name) with_id(sw_tibble(json[[name]], cols))
  )

  teams <- sw_tibble(
    list(c(side = "home", json$home), c(side = "away", json$away)),
    sw_cols_teams
  ) |>
    dplyr::rename(team_id = "id")

  tables$shots <- sw_add_shooter_strength(tables$shots, teams)

  recap <- c(
    list(
      game = sw_parse_recap_game(json),
      teams = with_id(teams),
      periods = with_id(sw_parse_periods(json$periods, teams))
    ),
    tables,
    # purrr::map() keeps these in the list even when they are NULL.
    purrr::map(
      rlang::set_names(c("live", "strength", "penalty_box", "on_ice")),
      \(name) json[[name]]
    )
  )

  structure(recap, class = "slotwork_recap")
}

sw_parse_recap_game <- function(json) {
  fields <- c(
    "game_id", "pwhl_game_id", "status", "final_label", "date",
    "start_time_tbd", "venue", "season", "season_series", "links",
    "generated_at", "content_hash"
  )

  sw_tibble(list(json[intersect(fields, names(json))]), sw_cols_game) |>
    dplyr::rename(
      start_time = "date",
      game_url = "links_game_url",
      watch_url = "links_watch_url"
    )
}

# The API gives shot strength from the home team's point of view, whoever took the
# shot. Add it from the shooting team's, which is how goals are reported.
sw_add_shooter_strength <- function(shots, teams) {
  side <- teams$side[match(shots$team_id, teams$team_id)]

  dplyr::mutate(
    shots,
    shooter_strength = dplyr::case_when(
      !.data$strength %in% c("PP", "SH") ~ .data$strength,
      .env$side == "home" ~ .data$strength,
      .env$side == "away" & .data$strength == "PP" ~ "SH",
      .env$side == "away" & .data$strength == "SH" ~ "PP"
    ),
    .after = "strength"
  )
}

# home_goals, away_goals, ... -> one row per period and side.
sw_parse_periods <- function(periods, teams) {
  sw_tibble(periods, sw_cols_periods) |>
    tidyr::pivot_longer(
      dplyr::matches("^(home|away)_"),
      names_to = c("side", ".value"),
      names_pattern = "^(home|away)_(.*)$"
    ) |>
    dplyr::left_join(
      dplyr::select(teams, "side", "team_id"),
      by = "side"
    ) |>
    dplyr::relocate("team_id", .after = "side")
}

#' @export
print.slotwork_recap <- function(x, ...) {
  game <- x$game
  home <- dplyr::filter(x$teams, .data$side == "home")
  away <- dplyr::filter(x$teams, .data$side == "away")
  score <- function(team) if (is.na(team$score)) "-" else team$score
  status <- dplyr::coalesce(game$final_label, game$status)
  rows <- purrr::map_int(purrr::keep(x, is.data.frame), nrow)

  cat(
    sprintf("<slotwork_recap> game %s\n", game$game_id),
    sprintf(
      "%s %s, %s %s (%s)\n",
      away$name, score(away), home$name, score(home), status
    ),
    sprintf("%s UTC, %s\n", format(game$start_time, "%Y-%m-%d %H:%M"), game$venue),
    "\nTables (rows):\n",
    paste0("  $", format(names(rows)), " ", format(rows), "\n"),
    "\nData: SlotWork, https://slotwork.com\n",
    sep = ""
  )
  invisible(x)
}

# Column types ---------------------------------------------------------------

sw_cols_player <- function(prefix) {
  cols <- c(
    id = "int", name = "chr", number = "int", position = "chr",
    headshot_url = "chr"
  )
  rlang::set_names(cols, paste0(prefix, "_", names(cols)))
}

sw_cols_clock <- c(
  period = "int", label = "chr", elapsed = "chr",
  period_seconds = "int", seconds_elapsed = "int"
)

sw_cols_game <- c(
  game_id = "int", pwhl_game_id = "int", status = "chr", final_label = "chr",
  date = "dttm", start_time_tbd = "lgl", venue = "chr",
  season_id = "int", season_label = "chr", season_playoff = "lgl",
  season_series_kind = "chr", season_series_meeting = "int",
  season_series_of = "int", season_series_home_wins = "int",
  season_series_away_wins = "int", season_series_label = "chr",
  links_game_url = "chr", links_watch_url = "chr",
  generated_at = "dttm", content_hash = "chr"
)

sw_cols_teams <- c(
  side = "chr", id = "int", abbreviation = "chr", name = "chr",
  score = "int", shots = "int", xg = "dbl", xg_5v5 = "dbl",
  pp_goals = "int", pp_opportunities = "int", faceoff_pct = "dbl",
  hits = "int", blocks = "int", pim = "int",
  logo_url = "chr", color = "chr"
)

sw_cols_periods <- c(
  period = "int", label = "chr",
  home_goals = "int", away_goals = "int",
  home_shots = "int", away_shots = "int",
  home_xg = "dbl", away_xg = "dbl"
)

sw_cols_recap <- list(
  goals = c(
    sw_cols_clock,
    team_id = "int", sw_cols_player("scorer"), assists = "list",
    strength = "chr", power_play = "lgl", short_handed = "lgl",
    empty_net = "lgl", home_score_after = "int", away_score_after = "int",
    xg = "dbl", shot_type = "chr", distance_ft = "dbl", rebound = "lgl",
    video_url = "chr"
  ),
  penalties = c(
    sw_cols_clock,
    team_id = "int", sw_cols_player("player"),
    infraction = "chr", minutes = "int",
    sw_cols_player("drawn_by"), drawn_source = "chr",
    served_from = "int", served_to = "int"
  ),
  goalies = c(
    team_id = "int", sw_cols_player("player"),
    saves = "int", shots_against = "int", goals_against = "int",
    xga = "dbl", gsax = "dbl", toi_seconds = "int"
  ),
  stars = c(
    rank = "int", team_id = "int", sw_cols_player("player"), line = "chr"
  ),
  skaters = c(
    team_id = "int", sw_cols_player("player"),
    position = "chr", number = "int",
    g = "int", a = "int", p = "int", sog = "int", pm = "int", pim = "int",
    hits = "int", blocks = "int", fo_wins = "int", fo_attempts = "int",
    toi_seconds = "int"
  ),
  shots = c(
    period = "int", seconds_elapsed = "int", team_id = "int",
    player_id = "int", goalie_id = "int", x = "dbl", y = "dbl", xg = "dbl",
    is_goal = "lgl", strength = "chr", shot_type = "chr",
    distance_ft = "dbl", slot = "lgl", rebound = "lgl"
  ),
  win_chance = c(seconds_elapsed = "int", home = "dbl"),
  lines = c(
    team_id = "int", kind = "chr", players = "list", toi_seconds = "int"
  ),
  goalie_changes = c(
    sw_cols_clock,
    team_id = "int", sw_cols_player("goalie_in"), sw_cols_player("goalie_out")
  ),
  starting_goalies = c(team_id = "int", sw_cols_player("player")),
  officials = c(role = "chr", name = "chr")
)
