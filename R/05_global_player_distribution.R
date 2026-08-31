# ==============================================================================
# 05_global_player_distribution.R
# ------------------------------------------------------------------------------
# Question: where in the world do professional CS:GO players come from?
#
# Approach: count unique players per country and plot as a choropleth
# (world heatmap).
#
# Output: figures/05_global_player_distribution.png
# ==============================================================================

source("R/00_config.R")
library(maps)

## ---- 1. Load data ------------------------------------------------------------
players_df <- load_csv_safe(PLAYERS_CSV)

## ---- 2. Count unique players per country --------------------------------------
player_counts_by_country <- players_df %>%
  filter(!is.na(country) & !is.na(player_name)) %>%
  select(player_name, country) %>%
  distinct() %>%
  count(country, name = "player_count", sort = TRUE)

## ---- 3. Standardize country names to match the `maps` package -----------------
player_counts_by_country <- player_counts_by_country %>%
  mutate(country = case_when(
    country == "United States"      ~ "USA",
    country == "United Kingdom"     ~ "UK",
    # Add further mismatches here as they're discovered.
    TRUE ~ country
  ))

world_map_data <- map_data("world")

map_data_with_players <- left_join(world_map_data, player_counts_by_country, by = c("region" = "country"))

## ---- 4. Visualize ---------------------------------------------------------------
player_map <- ggplot(map_data_with_players, aes(x = long, y = lat, group = group)) +
  geom_polygon(aes(fill = player_count), color = "white", linewidth = 0.1) +
  scale_fill_viridis_c(option = "plasma", na.value = "grey90", direction = -1) +
  labs(
    title    = "Global Distribution of Professional CS:GO Players",
    subtitle = "Heatmap showing the number of unique pro players per country",
    fill     = "Number of Players"
  ) +
  theme_void() +
  theme(
    legend.position  = "bottom",
    plot.title       = element_text(hjust = 0.5, face = "bold"),
    plot.subtitle    = element_text(hjust = 0.5)
  )

print(player_map)
ggsave(file.path(FIGURES_DIR, "05_global_player_distribution.png"), player_map, width = 10, height = 6, dpi = 150)
