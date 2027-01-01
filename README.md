# slotworkR

An R interface to the [SlotWork](https://slotwork.com) API for Professional
Women's Hockey League (PWHL) statistics. It returns schedules, live games and
full game recaps as tibbles.

## Installation

```r
# install.packages("pak")
pak::pak("kylehamilton/slotworkR")
```

## Usage

| Function | Returns |
|---|---|
| `slotwork_games()` | The schedule, with scores for completed games |
| `slotwork_live_games()` | Games in progress |
| `slotwork_recap()` | Everything about one game, as a list of tibbles |
| `slotwork_clear_cache()` | Deletes cached responses |

Every variable is described in the help pages: `?slotwork_games` for the schedule
and `?slotwork_recap_variables` for the tables in a game recap.

```r
library(slotworkR)
library(tidyverse)

games <- slotwork_games("2026-12-01", "2026-12-31")

recap <- slotwork_recap(330)
recap
recap$goals
```

### Top scorers over several games

Every table in a recap has a `game_id` column, so tables from different games can
be stacked:

```r
skaters <- games |>
  filter(str_starts(status, "Final")) |>
  slice_head(n = 5) |>
  pull(game_id) |>
  map(slotwork_recap) |>
  map("skaters") |>
  list_rbind()

skaters |>
  summarise(across(c(g, a, p, sog), sum), .by = c(player_id, player_name)) |>
  arrange(desc(p))
```


## API options

SlotWork asks users to keep their request rate modest and cache the results.
These options allow you to change the cache location and the requests made pre second.

```r
options(
  slotworkR.cache_dir = "~/.cache/slotworkR", # keep the cache between sessions
  slotworkR.rate = 1                          # requests per second
)
```

## Credit and terms

Data comes from [SlotWork](https://slotwork.com). **If you publish anything made with
it, credit SlotWork**. Use of the API is subject to the
[SlotWork terms of use](https://slotwork.com/terms/).

This package is not affiliated with Slotwork or the PWHL.
