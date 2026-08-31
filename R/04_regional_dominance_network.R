# ==============================================================================
# 04_regional_dominance_network.R
# ------------------------------------------------------------------------------
# Question: for a specific event, does geography (team region) explain
# who tends to beat whom?
#
# Approach: build the winner -> loser graph for one manually chosen event,
# infer each team's region from its players' nationalities, and color the
# star-layout network by region.
#
# Output: figures/04_regional_dominance_network.png
# ==============================================================================

source("R/00_config.R")
library(igraph)

## ---- 1. Load data -------------------------------------------------------------
results_df <- load_csv_safe(RESULTS_CSV)
players_df <- load_csv_safe(PLAYERS_CSV)

## ---- 2. Choose the target event and build the edge list -----------------------
# Update this to inspect a different event.
target_event_id <- 2720

tournament_data <- results_df %>%
  filter(event_id == target_event_id) %>%
  filter(!is.na(match_winner)) %>%
  mutate(
    winner_name = ifelse(match_winner == 1, as.character(team_1), as.character(team_2)),
    loser_name  = ifelse(match_winner == 1, as.character(team_2), as.character(team_1))
  ) %>%
  select(winner = winner_name, loser = loser_name) %>%
  na.omit()

## ---- 3. Build the graph and infer each team's region ---------------------------
g <- graph_from_data_frame(tournament_data, directed = TRUE)
g <- simplify(g, remove.multiple = TRUE, remove.loops = TRUE)

# A team's region is the region of its most common player nationality.
team_regions <- players_df %>%
  filter(!is.na(country) & !is.na(team)) %>%
  count(team, country) %>%
  group_by(team) %>%
  slice_max(order_by = n, n = 1) %>%
  ungroup() %>%
  mutate(region = case_when(
    country %in% c(
      "Denmark", "France", "Sweden", "Germany", "Poland", "Russia", "Ukraine",
      "Finland", "Spain", "Norway", "United Kingdom", "Netherlands", "Belgium",
      "Portugal", "Romania", "Slovakia", "Hungary", "Serbia", "Bulgaria",
      "Czech Republic", "Estonia", "Lithuania", "Switzerland", "Austria",
      "Bosnia and Herzegovina", "North Macedonia", "Belarus", "Kazakhstan"
    ) ~ "Europe",
    country %in% c("United States", "Canada", "Brazil", "Argentina", "Mexico") ~ "Americas",
    country %in% c(
      "China", "Australia", "Mongolia", "Thailand", "South Korea",
      "Indonesia", "Malaysia", "Singapore", "New Zealand", "Japan"
    ) ~ "Asia & Oceania",
    TRUE ~ "Other"
  )) %>%
  select(team, region) %>%
  distinct(team, .keep_all = TRUE)

graph_teams <- data.frame(team = V(g)$name)
graph_teams_with_regions <- graph_teams %>%
  left_join(team_regions, by = "team") %>%
  mutate(region = ifelse(is.na(region), "Other", region))

V(g)$region <- graph_teams_with_regions$region

## ---- 4. Visualize ----------------------------------------------------------------
V(g)$size         <- degree(g, mode = "out") * 2.5 + 5
V(g)$frame.color  <- "black"
V(g)$label.color  <- "black"
V(g)$label.cex    <- 0.8
V(g)$label.family <- "sans"

E(g)$arrow.size <- 0.2
E(g)$edge.color <- "gray80"
E(g)$curved     <- 0.1

region_names  <- unique(V(g)$region)
region_colors <- get_qualitative_palette(length(region_names))
names(region_colors) <- region_names
V(g)$color <- region_colors[V(g)$region]

set.seed(123)

if (vcount(g) > 0) {
  central_node <- V(g)[which.max(degree(g, mode = "out"))]

  png(file.path(FIGURES_DIR, "04_regional_dominance_network.png"), width = 1000, height = 800, res = 120)
  plot(
    g,
    layout = layout_as_star(g, center = central_node),
    main = paste("Dominance Network by Region for Event ID:", target_event_id),
    vertex.label = V(g)$name
  )
  legend(
    x = "topright",
    legend = names(region_colors),
    fill = region_colors,
    bty = "n",
    title = "Team Region",
    cex = 0.8
  )
  dev.off()
} else {
  message("No data found for event ID ", target_event_id, " — nothing to plot.")
}
