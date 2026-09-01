# CS:GO Esports Analytics

Data-driven analysis of professional CS:GO match data: economic strategy,
team playstyles, and tournament/network dynamics — built in R with the
tidyverse, igraph/ggraph, and ggplot2.

## Overview

This project explores three angles on competitive CS:GO using match economy,
results, and player roster data:

1. **Round economy** — does winning the pistol rounds actually predict
   winning the match?
2. **Playstyle profiling** — can teams be clustered into distinct economic
   playstyles (eco-heavy, force-buy-heavy, clinical full-buy finishers)?
3. **Network structure** — who dominates a tournament, which teams bridge
   different parts of the bracket, and how does that structure look when
   grouped by region or country?

## Project structure

```
csgo-esports-analytics/
├── README.md
├── main.R                            # runs every analysis end to end
├── .gitignore
├── data/
│   └── README.md                     # expected input files & schema
├── figures/                           # generated plots land here
└── R/
    ├── 00_config.R                    # shared paths, constants, helpers, theme
    ├── 01_pistol_round_impact.R       # pistol rounds -> match win rate
    ├── 02_team_playstyle_clustering.R # k-means clustering of team economy style
    ├── 03_tournament_dominance_network.R  # largest event: centrality + communities
    ├── 04_regional_dominance_network.R    # one event, colored by team region
    ├── 05_global_player_distribution.R    # world map of player nationalities
    └── 06_top_teams_by_country_network.R  # global network, top 5 teams/country
```

Each `R/0X_*.R` script is self-contained and can be run on its own; `main.R`
simply sources them in order.

## Dataset

Professional CS:GO match data spanning **2015-10-07 to 2020-02-27**:
~27,200 unique matches, ~4,150 teams, and per-round economy data, sourced
from HLTV match records.

## Analyses & results

### 1. Pistol round impact
Joins `economy.csv` and `results.csv` **on `match_id` *and* `_map`** (both
files have one row per map, so joining on `match_id` alone would pair a
map's economy data with the wrong map's winner in any Bo3/Bo5 series), works
out how many pistol rounds (round 1 and round 16) each team won that map,
and computes that map's win % for teams that won 0, 1, or 2 pistols.

![Pistol round impact](figures/01_pistol_round_impact.png)

Winning both pistol rounds more than doubles a team's win rate versus
winning neither (69.3% vs. 30.7%) — winning exactly one pistol tracks a
coin-flip almost exactly (50.0%), which is a nice sanity check on the data.

### 2. Team playstyle clustering
Reshapes round-by-round equipment values into long format (keeping `_map`
alongside `match_id` throughout, for the same reason as above), engineers
three features per team — `force_buy_rate`, `eco_round_rate`,
`full_buy_win_pct` — scales them, and runs k-means. The elbow method
supports k = 3:

![Elbow method](figures/02a_elbow_method.png)

The three resulting clusters separate cleanly along the first two principal
components:

![Playstyle clusters](figures/02b_playstyle_clusters.png)

k-means cluster numbering is arbitrary and can reshuffle if the input data
changes, so labels are assigned by reading `kmeans_result$centers` (printed
when the script runs), not hard-coded to a cluster index — see the comment
in the script before changing the data.

### 3. Tournament dominance network
Builds a directed winner → loser graph for the tournament with the most
distinct matches in the dataset (**ESL Pro League Season 3**). Results.csv
has one row per map, so a Bo3/Bo5 series is de-duplicated to a single
match before building edges — otherwise a series would count as 2-3 wins
instead of 1. Reports out-degree (wins), betweenness, and eigenvector
centrality, detects communities with Louvain clustering, and plots a star
layout centered on the top team:

![Tournament dominance network](figures/03_tournament_dominance_network.png)

### 4. Regional dominance network
Same idea as (3), for **PGL Major Kraków 2017** (event ID 2720), with each
team colored by the region inferred from its players' nationalities:

![Regional dominance network](figures/04_regional_dominance_network.png)

### 5. Global player distribution
A choropleth of the number of unique professional players per country,
built from `players.csv`:

![Global player distribution](figures/05_global_player_distribution.png)

### 6. Top teams by country network
The full global winner → loser graph spans 1,500+ teams across 76
countries — plotting every country's top 5 would be an unreadable hairball,
so this keeps only the **top 10 countries by total wins** and their
**top 4 teams each** (~40 nodes), laid out on a custom circular layout —
one angular sector per country — using `ggraph`:

![Top teams by country network](figures/06_top_teams_by_country_network.png)

`TOP_N_COUNTRIES` and `TOP_TEAMS_PER_COUNTRY` at the top of the script
control this trade-off between detail and legibility.

## Setup

Requires R (≥ 4.1) and the following packages (installed automatically by
`R/00_config.R` if missing):

```r
install.packages(c(
  "dplyr", "tidyr", "ggplot2", "cluster",
  "igraph", "ggraph", "maps", "RColorBrewer"
))
```

## Data

Place the three input files in `data/` (not tracked in git — see
[`data/README.md`](data/README.md) for the expected schema):

```
data/economy.csv
data/results.csv
data/players.csv
```

## Usage

From the project root:

```bash
Rscript main.R
```

or open the project in RStudio and run `main.R`, or step through the
individual scripts in `R/` interactively. Figures are saved to `figures/`.
