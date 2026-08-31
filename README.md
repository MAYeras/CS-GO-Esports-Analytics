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

## Analyses

### 1. Pistol round impact
Joins `economy.csv` and `results.csv`, works out how many pistol rounds
(round 1 and round 16) each team won, and computes match win % for teams
that won 0, 1, or 2 pistols.

### 2. Team playstyle clustering
Reshapes round-by-round equipment values into long format, engineers three
features per team — `force_buy_rate`, `eco_round_rate`, `full_buy_win_pct` —
scales them, and runs k-means (k chosen via the elbow method). Clusters are
visualized in 2D via PCA and labeled with descriptive playstyle names.

### 3. Tournament dominance network
Builds a directed winner → loser graph for the tournament with the most
matches in the dataset. Reports out-degree (wins), betweenness, and
eigenvector centrality, detects communities with Louvain clustering, and
plots a star layout centered on the top team.

### 4. Regional dominance network
Same idea as (3) but for one specific event, with each team colored by the
region inferred from its players' nationalities.

### 5. Global player distribution
A choropleth map of the number of unique professional players per country,
built from `players.csv`.

### 6. Top teams by country network
Builds the global winner → loser graph, keeps the top 5 teams per country by
win count, and lays them out on a custom circular layout — one angular
sector per country — using `ggraph`.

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
