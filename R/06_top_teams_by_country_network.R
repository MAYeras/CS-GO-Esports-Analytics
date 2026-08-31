# ==============================================================================
# 06_top_teams_by_country_network.R
# ------------------------------------------------------------------------------
# Question: among each country's top teams, how does global dominance look
# when we lay every country's contenders out around its own "spoke"?
#
# Approach: build the global winner -> loser graph across all matches, infer
# each team's country from its players, keep the top 5 teams per country by
# wins, and lay them out on a custom circular layout (one angular sector per
# country, radius shrinking with win count) using ggraph.
#
# Output: figures/06_top_teams_by_country_network.png
# ==============================================================================

source("R/00_config.R")
library(igraph)
library(ggraph)

## ---- 1. Load data --------------------------------------------------------------
results_df <- load_csv_safe(RESULTS_CSV)
players_df <- load_csv_safe(PLAYERS_CSV)

## ---- 2. Build the global winner -> loser edge list ------------------------------
tournament_data <- results_df %>%
  filter(!is.na(match_winner)) %>%
  mutate(
    winner_name = ifelse(match_winner == 1, as.character(team_1), as.character(team_2)),
    loser_name  = ifelse(match_winner == 1, as.character(team_2), as.character(team_1))
  ) %>%
  select(winner = winner_name, loser = loser_name) %>%
  na.omit()

## ---- 3. Build the graph, keep the main component, infer country ----------------
g <- graph_from_data_frame(tournament_data, directed = TRUE)

components <- clusters(g, mode = "weak")
main_component_nodes <- V(g)[components$membership == which.max(components$csize)]
g <- induced_subgraph(g, main_component_nodes)
g <- simplify(g, remove.multiple = TRUE, remove.loops = TRUE)

# A team's country is the most common nationality among its players.
team_countries <- players_df %>%
  filter(!is.na(country) & !is.na(team)) %>%
  count(team, country) %>%
  group_by(team) %>%
  slice_max(order_by = n, n = 1, with_ties = FALSE) %>%
  ungroup() %>%
  select(team, country)

graph_teams <- data.frame(team = V(g)$name)
graph_teams_with_country <- graph_teams %>%
  left_join(team_countries, by = "team") %>%
  mutate(country = ifelse(is.na(country), "Unknown", country))

V(g)$country <- graph_teams_with_country$country
V(g)$wins    <- degree(g, mode = "out")

## ---- 4. Keep only the top 5 teams per country by wins ---------------------------
top_teams_per_country <- data.frame(
  name    = V(g)$name,
  country = V(g)$country,
  wins    = V(g)$wins
) %>%
  group_by(country) %>%
  slice_max(order_by = wins, n = 5, with_ties = FALSE) %>%
  ungroup()

g_filtered <- induced_subgraph(g, V(g)[name %in% top_teams_per_country$name])

avg_degree <- mean(degree(g_filtered))
cat("Average degree of the filtered network:", round(avg_degree, 2), "\n")

## ---- 5. Custom circular layout: one sector per country --------------------------
unique_countries <- sort(unique(V(g_filtered)$country))
country_angles   <- setNames(
  seq(0, 2 * pi, length.out = length(unique_countries) + 1)[-1],
  unique_countries
)
max_log_degree <- max(log1p(V(g_filtered)$wins))

layout_matrix <- matrix(0, nrow = vcount(g_filtered), ncol = 2)
for (i in seq_len(vcount(g_filtered))) {
  node_country <- V(g_filtered)$country[i]
  angle  <- country_angles[node_country]
  radius <- (max_log_degree - log1p(V(g_filtered)$wins[i])) + 4
  layout_matrix[i, 1] <- radius * cos(angle)
  layout_matrix[i, 2] <- radius * sin(angle)
}

## ---- 6. Visualize with ggraph ----------------------------------------------------
set.seed(42)

country_names  <- unique(V(g_filtered)$country)
country_colors <- get_qualitative_palette(length(country_names))
names(country_colors) <- country_names

network_plot <- ggraph(g_filtered, layout = layout_matrix) +
  geom_edge_fan(aes(color = node1.country), alpha = 0.6, arrow = arrow(length = unit(1.5, "mm")), width = 0.4) +
  geom_node_point(aes(color = country, size = wins)) +
  scale_color_manual(values = country_colors, guide = "none") +
  scale_edge_color_manual(values = country_colors, guide = "none") +
  scale_size_continuous(range = c(2, 10), guide = "none") +
  labs(title = paste("Average Degree:", round(avg_degree, 2))) +
  theme_graph(base_family = "sans") +
  theme(
    legend.position = "none",
    plot.title = element_text(hjust = 0.5, size = 16, face = "bold")
  )

print(network_plot)
ggsave(file.path(FIGURES_DIR, "06_top_teams_by_country_network.png"), network_plot, width = 9, height = 9, dpi = 150)
