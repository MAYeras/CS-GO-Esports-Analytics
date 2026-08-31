# ==============================================================================
# 02_team_playstyle_clustering.R
# ------------------------------------------------------------------------------
# Question: can teams be grouped into distinct "playstyles" based on their
# economic decisions (eco rounds, force buys, full-buy efficiency)?
#
# Approach: engineer per-team economy features from round-level data, scale
# them, and cluster with k-means. Visualize clusters via PCA.
#
# Output: figures/02a_elbow_method.png, figures/02b_playstyle_clusters.png
# ==============================================================================

source("R/00_config.R")
library(cluster)

## ---- 1. Load data -----------------------------------------------------------
economy_df <- load_csv_safe(ECONOMY_CSV)

## ---- 2. Reshape wide -> long (one row per team per round) -------------------
# The raw data has one row per match with per-round columns (e.g. "1_t1",
# "1_winner", ...). We need one row per (match, round, team) to compute
# round-level features.

# 2a. Equipment value per round per team
econ_long <- economy_df %>%
  select(match_id, team_1, team_2, matches("^[0-9]+_t[12]$")) %>%
  pivot_longer(
    cols = -c(match_id, team_1, team_2),
    names_to = "round_team",
    values_to = "equipment_value"
  ) %>%
  separate(round_team, into = c("round", "team_id"), sep = "_t", convert = TRUE) %>%
  mutate(team = ifelse(team_id == 1, team_1, team_2)) %>%
  select(match_id, round, team, equipment_value)

# 2b. Round winner per round
winners_long <- economy_df %>%
  select(match_id, team_1, team_2, matches("^[0-9]+_winner$")) %>%
  pivot_longer(
    cols = -c(match_id, team_1, team_2),
    names_to = "round_winner_col",
    values_to = "winner_indicator"
  ) %>%
  mutate(round = as.integer(gsub("_winner", "", round_winner_col))) %>%
  mutate(round_winner_name = ifelse(winner_indicator == 1, team_1, team_2)) %>%
  select(match_id, round, round_winner_name)

# 2c. Combine into one row per (match, round, team)
full_long_data <- econ_long %>%
  left_join(winners_long, by = c("match_id", "round")) %>%
  mutate(won_round = (team == round_winner_name)) %>%
  filter(!is.na(equipment_value), !is.na(won_round))

## ---- 3. Engineer per-team playstyle features --------------------------------
team_style_features <- full_long_data %>%
  group_by(team) %>%
  filter(n() > 200) %>%  # keep teams with enough rounds for stable estimates
  summarise(
    force_buy_rate = sum(equipment_value >= ECO_ROUND_THRESH & equipment_value < FULL_BUY_THRESH) / n(),
    eco_round_rate = sum(equipment_value < ECO_ROUND_THRESH) / n(),
    # +1e-6 in the denominator avoids division by zero for teams with no full buys
    full_buy_win_pct = sum(won_round[equipment_value >= FULL_BUY_THRESH], na.rm = TRUE) /
      (sum(equipment_value >= FULL_BUY_THRESH) + 1e-6),
    .groups = "drop"
  ) %>%
  na.omit()

## ---- 4. K-means clustering ---------------------------------------------------
features_for_clustering <- team_style_features %>%
  select(force_buy_rate, eco_round_rate, full_buy_win_pct)

scaled_features <- scale(features_for_clustering)

# 4a. Elbow method to sanity-check the choice of k
wss <- (nrow(scaled_features) - 1) * sum(apply(scaled_features, 2, var))
for (i in 2:15) wss[i] <- sum(kmeans(scaled_features, centers = i)$withinss)

png(file.path(FIGURES_DIR, "02a_elbow_method.png"), width = 800, height = 600, res = 120)
plot(
  1:15, wss, type = "b",
  xlab = "Number of Clusters", ylab = "Within-Groups Sum of Squares",
  main = "Elbow Method to Find Optimal k"
)
dev.off()

# 4b. Fit k-means with the chosen k
set.seed(123)
k <- 3
kmeans_result <- kmeans(scaled_features, centers = k, nstart = 25)

team_style_features$cluster <- as.factor(kmeans_result$cluster)
cat("Cluster centers (define the playstyles):\n")
print(kmeans_result$centers)

## ---- 5. Interpret and visualize clusters ------------------------------------
# NOTE: the mapping of cluster number -> label below assumes a specific
# ordering from kmeans(); re-check `kmeans_result$centers` after any change
# to the input data and relabel accordingly.
cluster_labels <- c(
  `1` = "Passive & Ineffective",
  `2` = "Reckless Gamblers",
  `3` = "Clinical Finishers"
)
team_style_features$playstyle <- recode_factor(team_style_features$cluster, !!!cluster_labels)

# Reduce to 2D with PCA purely for visualization
pca_result <- prcomp(scaled_features)
pca_data <- as.data.frame(pca_result$x)
pca_data$playstyle <- team_style_features$playstyle

cluster_plot <- ggplot(pca_data, aes(x = PC1, y = PC2, color = playstyle)) +
  geom_point(alpha = 0.7, size = 3) +
  labs(
    title    = "Team Playstyle Clusters",
    subtitle = "Visualized using the first two principal components",
    x        = "Principal Component 1",
    y        = "Principal Component 2",
    color    = "Playstyle Cluster"
  ) +
  theme_report() +
  scale_color_brewer(palette = "Set1")

print(cluster_plot)
ggsave(file.path(FIGURES_DIR, "02b_playstyle_clusters.png"), cluster_plot, width = 8, height = 6, dpi = 150)
