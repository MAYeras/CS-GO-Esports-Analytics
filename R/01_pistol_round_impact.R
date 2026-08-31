# ==============================================================================
# 01_pistol_round_impact.R
# ------------------------------------------------------------------------------
# Question: how much does winning pistol rounds (rounds 1 and 16) influence
# a team's chances of winning the overall match?
#
# Output: a bar chart of match win % by number of pistol rounds won (0, 1, 2),
# saved to figures/01_pistol_round_impact.png
# ==============================================================================

source("R/00_config.R")

## ---- 1. Load data ---------------------------------------------------------
economy_df <- load_csv_safe(ECONOMY_CSV)
results_df <- load_csv_safe(RESULTS_CSV)

## ---- 2. Join economy + results, resolve the match winner -------------------
# results.csv doesn't have a fixed, guaranteed column name for "who won"
# across dataset versions, so we detect it: the winner indicator column is
# whichever one (besides match_id) only ever contains 1 or 2.
winner_indicator_col <- NA
for (col_name in setdiff(names(results_df), "match_id")) {
  col_values <- results_df[[col_name]]
  if (all(na.omit(col_values) %in% c(1, 2))) {
    winner_indicator_col <- col_name
    break
  }
}

if (is.na(winner_indicator_col)) {
  stop(
    "Could not find a winner-indicator column in results.csv. ",
    "Expected a column (besides match_id) containing only 1s and 2s.",
    call. = FALSE
  )
}

results_subset_df <- results_df %>%
  select(match_id, winner_indicator = all_of(winner_indicator_col))

# many-to-many because one match_id can span multiple maps in economy.csv
full_data <- economy_df %>%
  left_join(results_subset_df, by = "match_id", relationship = "many-to-many") %>%
  mutate(
    winner_name = case_when(
      winner_indicator == 1 ~ as.character(team_1),
      winner_indicator == 2 ~ as.character(team_2),
      TRUE ~ NA_character_
    ),
    # Pistol rounds are round 1 and round 16 (second-half pistol)
    team1_pistols_won = (`1_winner` == 1) + (`16_winner` == 1),
    team2_pistols_won = (`1_winner` == 2) + (`16_winner` == 2)
  )

## ---- 3. Reshape to one row per team per match -------------------------------
team1_data <- full_data %>%
  select(match_id, team = team_1, pistol_rounds_won = team1_pistols_won, winner_name)

team2_data <- full_data %>%
  select(match_id, team = team_2, pistol_rounds_won = team2_pistols_won, winner_name)

analysis_df <- bind_rows(team1_data, team2_data) %>%
  mutate(
    team = as.character(team),
    won_the_match = (team == winner_name)
  )

## ---- 4. Summarize win % by number of pistols won ----------------------------
final_summary <- analysis_df %>%
  filter(!is.na(pistol_rounds_won)) %>%
  group_by(pistol_rounds_won) %>%
  summarise(
    total_teams    = n(),
    matches_won    = sum(won_the_match, na.rm = TRUE),
    win_percentage = mean(won_the_match, na.rm = TRUE) * 100,
    .groups = "drop"
  ) %>%
  arrange(pistol_rounds_won)

cat("Analysis of Match Win Percentage based on Pistol Rounds Won:\n")
print(as.data.frame(final_summary))

## ---- 5. Visualize -----------------------------------------------------------
pistol_plot <- ggplot(
  final_summary,
  aes(x = factor(pistol_rounds_won), y = win_percentage, fill = factor(pistol_rounds_won))
) +
  geom_bar(stat = "identity", show.legend = FALSE, width = 0.7) +
  geom_text(aes(label = sprintf("%.1f%%", win_percentage)), vjust = -0.5, size = 5) +
  scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, 10)) +
  scale_fill_brewer(palette = "YlOrRd") +
  labs(
    title    = "Impact of Winning Pistol Rounds on Winning the Match in CS:GO",
    subtitle = "Based on the provided dataset",
    x        = "Number of Pistol Rounds Won by a Team",
    y        = "Overall Match Win Percentage (%)"
  ) +
  theme_report(base_size = 15)

print(pistol_plot)
ggsave(file.path(FIGURES_DIR, "01_pistol_round_impact.png"), pistol_plot, width = 8, height = 6, dpi = 150)
