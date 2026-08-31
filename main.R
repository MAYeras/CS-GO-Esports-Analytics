# ==============================================================================
# main.R
# ------------------------------------------------------------------------------
# Runs the full CS:GO esports analytics pipeline end to end.
# Make sure economy.csv, results.csv and players.csv are in data/ first
# (see data/README.md), then from the project root run:
#
#   Rscript main.R
#
# or source() this file from an R session / RStudio.
# ==============================================================================

analysis_scripts <- c(
  "R/01_pistol_round_impact.R",
  "R/02_team_playstyle_clustering.R",
  "R/03_tournament_dominance_network.R",
  "R/04_regional_dominance_network.R",
  "R/05_global_player_distribution.R",
  "R/06_top_teams_by_country_network.R"
)

for (script in analysis_scripts) {
  cat("\n==============================================================\n")
  cat("Running:", script, "\n")
  cat("==============================================================\n")
  source(script)
}

cat("\nAll analyses complete. Figures saved to figures/\n")
