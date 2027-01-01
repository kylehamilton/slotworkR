#' Variables in a game recap
#'
#' A data dictionary for every table returned by [slotwork_recap()]. For the
#' schedule, see [slotwork_games()].
#'
#' These descriptions are from  [API documentation](https://slotwork.com/api),
#' [glossary](https://slotwork.com/glossary/) and
#' [methodology](https://slotwork.com/methodology/) on the Slotwork website.
#'
#' Every table starts with `game_id` (integer), SlotWork's id for the game, so
#' that tables from several games can be row-bound.
#'
#' @section Players:
#' Wherever a player appears, the same five variables describe her, with a prefix
#' for her role, such as `player_id`, `scorer_id` or `goalie_in_id`. In the
#' `assists` and `players` list-columns they have no prefix.
#'
#' * `id` (integer): SlotWork's player id. Use this, not the name, for joins.
#' * `name` (character): full name.
#' * `number` (integer): sweater number.
#' * `position` (character): `"C"`, `"LW"`, `"RW"`, `"LD"`, `"RD"` or `"G"`, or
#'   the less specific `"F"` (forward) or `"D"` (defender).
#' * `headshot_url` (character): address of a photo.
#'
#' @section Game clock:
#' Several tables place an event in time with these variables.
#'
#' * `period` (integer): 1 to 3 for regulation, 4 and up for overtime. In a
#'   regular-season shootout game, 4 is overtime and 5 is the shootout.
#' * `label` (character): the period as text: `"1st"`, `"2nd"`, `"3rd"`, `"OT"`,
#'   `"2OT"`, `"3OT"` and so on, or `"SO"`.
#' * `elapsed` (character): time into the period, as `"MM:SS"`.
#' * `period_seconds` (integer): the same, in seconds.
#' * `seconds_elapsed` (integer): seconds since the start of the game. The 2nd
#'   period starts at 1200, the 3rd at 2400 and overtime at 3600.
#'
#' @section Expected goals:
#' Expected goals (xG) is the probability that a shot scores.
#'
#' @section The game table:
#' One row describing the game.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `pwhl_game_id` (integer): the league's game id.
#' * `status` (character): `"scheduled"`, `"live"` or `"final"`. This is not the
#'   same as `status` in [slotwork_games()].
#' * `final_label` (character): `"Final"`, `"Final OT"`, `"Final 2OT"` and so on,
#'   or `"Final SO"`. `NA` until the game is over.
#' * `start_time` (date-time): scheduled start, in UTC.
#' * `start_time_tbd` (logical): is the start time still to be decided? If so,
#'   ignore the time in `start_time`.
#' * `venue` (character): arena and city, as `"Arena | City"`.
#' * `season_id` (integer): SlotWork's season id. The playoffs are a separate
#'   season from the regular season before them.
#' * `season_label` (character): such as `"2026-27"` or `"2024-25 Playoffs"`.
#' * `season_playoff` (logical): is this a playoff game?
#' * `season_series_kind` (character): `"regular"` for the season series between
#'   the two teams, `"playoff"` for a playoff series.
#' * `season_series_meeting` (integer): which game of the series this is.
#' * `season_series_of` (integer): scheduled games in the season series, or the
#'   maximum length of the playoff series.
#' * `season_series_home_wins`, `season_series_away_wins` (integer): series wins
#'   so far for this game's home and away teams.
#' * `season_series_label` (character): the state of the series as text, such as
#'   `"Series tied 1-1"`.
#' * `game_url` (character): the game's page on SlotWork, handy for giving credit.
#' * `watch_url` (character): the league's video of the game on YouTube, or `NA`.
#' * `generated_at` (date-time): when SlotWork built this recap, in UTC.
#' * `content_hash` (character): a fingerprint of the recap that changes only when
#'   a number changes.
#'
#' @section The teams table:
#' One row per team, with totals for the game.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `side` (character): `"home"` or `"away"`.
#' * `team_id` (integer): SlotWork's team id, used in all the other tables.
#' * `abbreviation`, `name` (character): such as `"BOS"` and `"Boston Fleet"`.
#' * `score` (integer): final or current score. The winner of a shootout is
#'   credited with one extra goal. `NA` before the game.
#' * `shots` (integer): shots on goal, including those into an empty net.
#' * `xg` (number): expected goals in all situations.
#' * `xg_5v5` (number): expected goals at 5-on-5.
#' * `pp_goals` (integer): power-play goals.
#' * `pp_opportunities` (integer): power plays.
#' * `faceoff_pct` (number): percentage of faceoffs won, from 0 to 100.
#' * `hits` (integer): hits delivered.
#' * `blocks` (integer): opponents' shots blocked.
#' * `pim` (integer): penalty minutes, including bench penalties.
#' * `logo_url` (character): address of the team's logo.
#' * `color` (character): a team color as a hex code, ready for
#'   `ggplot2::scale_colour_identity()`.
#'
#' @section The periods table:
#' One row per period and team. Goals, shots and expected goals add up to the
#' `teams` table.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `period`, `label` (integer, character): see *Game clock*.
#' * `side` (character): `"home"` or `"away"`.
#' * `team_id` (integer): the team this row describes.
#' * `goals` (integer): goals scored. In the `"SO"` row, 1 for the winner.
#' * `shots` (integer): shots on goal. Always 0 for a shootout.
#' * `xg` (number): expected goals.
#'
#' @section The goals table:
#' One row per goal, in order. Shootout goals are not included.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `period`, `label`, `elapsed`, `period_seconds`, `seconds_elapsed`: when the
#'   goal was scored; see *Game clock*.
#' * `team_id` (integer): the team that scored.
#' * `scorer_id`, `scorer_name`, `scorer_number`, `scorer_position`, `scorer_headshot_url`:
#'   the goal scorer; see *Players*.
#' * `assists` (list): a tibble per goal with the players who assisted, primary
#'   assist first. For an unassisted goal it has no rows and no columns.
#' * `strength` (character): the situation for the team that scored: `"EV"` even
#'   strength, `"PP"` power play, `"SH"` short-handed or `"EN"` empty net. An
#'   empty-net goal is `"EN"` whatever the number of skaters.
#' * `power_play`, `short_handed`, `empty_net` (logical): the same information as
#'   flags. A goal can be both short-handed and into an empty net.
#' * `home_score_after`, `away_score_after` (integer): the score once this goal is
#'   counted.
#' * `xg` (number): the shot's expected goals. `NA` for empty-net goals.
#' * `shot_type` (character): `"Wrist"`, `"Snap"`, `"Slap"`, `"Backhand"`, `"Tip"`,
#'   or `"Default"` when the league did not record a type.
#' * `distance_ft` (number): distance from the net, in feet.
#' * `rebound` (logical): did the shot come within three seconds of another by the
#'   same team?
#' * `video_url` (character): link to the goal in the league's game video, or `NA`.
#'
#' @section The penalties table:
#' One row per penalty, in order.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `period`, `label`, `elapsed`, `period_seconds`, `seconds_elapsed`: when the
#'   penalty was called; see *Game clock*.
#' * `team_id` (integer): the penalised team.
#' * `player_id`, `player_name`, `player_number`, `player_position`, `player_headshot_url`:
#'   the penalised player; see *Players*. `NA` for a bench penalty, such as too
#'   many players.
#' * `infraction` (character): the offence, in the league's wording, which is not
#'   always consistent between games.
#' * `minutes` (integer): length of the penalty: 2, 5 or 10.
#' * `drawn_by_id`, `drawn_by_name`, `drawn_by_number`, `drawn_by_position`, `drawn_by_headshot_url`:
#'   the opponent who was fouled; see *Players*. `NA` when not known.
#' * `drawn_source` (character): how the `drawn_by_` player was identified. `"model"`
#'   appears to mean SlotWork's estimate and `"manual"` that a person entered it.
#'   `NA` when nobody is named.
#' * `served_from`, `served_to` (integer): when the penalty began and ended, in
#'   seconds since the start of the game. A minor ends early when the other team
#'   scores on the power play. `NA` for some penalties, such as misconducts and
#'   offsetting minors.
#'
#' @section The goalies table:
#' One row per goalie who played.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `team_id` (integer): the goalie's team.
#' * `player_id`, `player_name`, `player_number`, `player_position`, `player_headshot_url`:
#'   the goalie; see *Players*.
#' * `saves` (integer): shots stopped.
#' * `shots_against` (integer): saves plus goals against. Shots into an empty net
#'   do not count, so this can be lower than the opponent's `shots`.
#' * `goals_against` (integer): goals allowed, without empty-net and shootout goals.
#' * `xga` (number): expected goals against.
#' * `gsax` (number): goals saved above expected, `xga - goals_against`. Positive
#'   means the goalie allowed fewer goals than expected.
#' * `toi_seconds` (integer): time on ice, in seconds.
#'
#' @section The stars table:
#' The three stars of the game.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `rank` (integer): 1 for the first star, up to 3.
#' * `team_id` (integer): the player's team.
#' * `player_id`, `player_name`, `player_number`, `player_position`, `player_headshot_url`:
#'   the player; see *Players*.
#' * `line` (character): her game in brief, such as `"1G 3A 6 SOG"` or
#'   `"41 of 43 saves"`.
#'
#' @section The skaters table:
#' One row per skater who dressed.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `team_id` (integer): the skater's team.
#' * `player_id`, `player_name`, `player_number`, `player_position`, `player_headshot_url`:
#'   the skater; see *Players*.
#' * `position`, `number` (character, integer): the same as `player_position` and
#'   `player_number`. The API sends both.
#' * `g`, `a`, `p` (integer): goals, assists and points.
#' * `sog` (integer): shots on goal.
#' * `pm` (integer): plus/minus: goals for minus goals against while she was on the
#'   ice, leaving out power-play goals.
#' * `pim` (integer): penalty minutes.
#' * `hits` (integer): hits delivered.
#' * `blocks` (integer): shots blocked.
#' * `fo_wins`, `fo_attempts` (integer): faceoffs won and taken.
#' * `toi_seconds` (integer): time on ice, in seconds. 0 if she dressed but did not
#'   play.
#'
#' @section The shots table:
#' One row per shot on goal, including goals. Blocked shots, missed shots, penalty
#' shots and shootout attempts are not included.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `period`, `seconds_elapsed` (integer): see *Game clock*.
#' * `team_id` (integer): the team that shot.
#' * `player_id` (integer): the shooter. Names are in the `skaters` table.
#' * `goalie_id` (integer): the opposing goalie. An empty-net shot may still name
#'   the goalie who was pulled, or be `NA`.
#' * `x`, `y` (number): location on a rink drawn 600 units long and 300 wide, with
#'   centre ice at (300, 150) and the nets near (33, 150) and (567, 150). See
#'   *Shot locations*.
#' * `xg` (number): expected goals. `NA` for shots into an empty net.
#' * `is_goal` (logical): did it go in?
#' * `strength` (character): `"EV"`, `"PP"`, `"SH"` or `"EN"`, **from the home
#'   team's point of view**, as the API sends it. See *Shot strength*.
#' * `shooter_strength` (character): the same from the shooting team's point of
#'   view, like `strength` in the `goals` table. Added by slotworkR.
#' * `shot_type` (character): as in the `goals` table.
#' * `distance_ft` (number): distance in feet to whichever net is nearer, so it is
#'   too short for a shot from a team's own half.
#' * `slot` (logical): was the shot from close in, within about 20 feet of the net?
#'   Always `FALSE` for empty-net shots.
#' * `rebound` (logical): as in the `goals` table.
#'
#' @section Shot strength:
#' The API's `strength` in the `shots` table is `"PP"` when the *home* team had the
#' extra skater and `"SH"` when the *away* team did, whoever took the shot. An away
#' team's power-play shots are therefore marked `"SH"`. slotworkR adds
#' `shooter_strength`, which swaps the two for away teams so that it means the same
#' as `strength` in the `goals` table. For most purposes, use `shooter_strength`.
#'
#' @section Shot locations:
#' The rink is 200 by 85 feet, so the two axes have different scales. To convert to
#' feet from centre ice:
#'
#' ```r
#' recap$shots |>
#'   mutate(x_ft = (x - 300) / 3, y_ft = (y - 150) * 85 / 300)
#' ```
#'
#' Teams do not appear to change ends between periods: the home team usually
#' shoots at the net with the lower `x`. This does not hold for every game and
#' period, so check before relying on it.
#'
#' @section The win_chance table:
#' The home team's chance of winning, updated through the game.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `seconds_elapsed` (integer): see *Game clock*. The first row, at 0, is the
#'   chance before the game.
#' * `home` (number): probability that the home team wins, from 0 to 1. The away
#'   team's is `1 - home`. The last row is often not exactly 0 or 1, and for a game
#'   decided in a shootout it ends at 0.5.
#'
#' @section The lines table:
#' Each team's most used forward lines and defence pairs: four lines and three
#' pairs per team.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `team_id` (integer): the players' team.
#' * `kind` (character): `"F"` for a forward line, `"D"` for a defence pair.
#' * `players` (list): a tibble per row with the three forwards or two defenders;
#'   see *Players*. A player can be in more than one row.
#' * `toi_seconds` (integer): time the group played together, in seconds.
#'
#' @section The goalie_changes table:
#' One row each time a goalie enters or leaves the net, including the starters and
#' goalies pulled for an extra skater.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `period`, `label`, `elapsed`, `period_seconds`, `seconds_elapsed`: when it
#'   happened; see *Game clock*.
#' * `team_id` (integer): the goalie's team.
#' * `goalie_in_id`, `goalie_in_name`, `goalie_in_number`, `goalie_in_position`, `goalie_in_headshot_url`:
#'   the goalie who entered; see *Players*. `NA` when the net was left empty.
#' * `goalie_out_id`, `goalie_out_name`, `goalie_out_number`, `goalie_out_position`, `goalie_out_headshot_url`:
#'   the goalie who left; see *Players*. `NA` for the start of a game or a return to
#'   an empty net.
#'
#' @section The starting_goalies table:
#' One row per team.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `team_id` (integer): the goalie's team.
#' * `player_id`, `player_name`, `player_number`, `player_position`, `player_headshot_url`:
#'   the goalie who started; see *Players*.
#'
#' @section The officials table:
#' One row per official. Empty for many older games.
#'
#' * `game_id` (integer): SlotWork's game id.
#' * `role` (character): `"referee"` or `"linesperson"`.
#' * `name` (character): full name.
#'
#' @seealso [slotwork_recap()], [slotwork_games()]
#' @name slotwork_recap_variables
#' @aliases recap_variables
NULL
