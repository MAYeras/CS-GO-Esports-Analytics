# Data folder

This project expects three CSV files here (not included in the repo — see
`.gitignore`):

| File | Description |
|---|---|
| `economy.csv` | Per-match, per-round equipment (buy) values and round winners. Includes columns like `match_id`, `team_1`, `team_2`, `1_t1`/`1_t2` (equipment value per team per round), `1_winner`...`16_winner` (round winner indicators). |
| `results.csv` | Per-match results. Includes `match_id`, `event_id`, `team_1`, `team_2`, and a match-winner indicator column (1 or 2). |
| `players.csv` | Player roster info. Includes `player_name`, `team`, `country`. |

Place the raw files directly in this folder, e.g.:

```
data/
├── economy.csv
├── results.csv
└── players.csv
```

The scripts in `R/` read from these paths via `R/00_config.R`.
