# ==============================================================================
# 03_tournament_dominance_network.R
# ------------------------------------------------------------------------------
# Question: within the tournament with the most matches, who dominates,
# who bridges different parts of the bracket, and do natural "competitive
# clusters" of teams emerge?
#
# Approach: build a directed winner -> loser graph for the largest event,
# compute degree / betweenness / eigenvector centrality, detect communities
# with Louvain, and visualize with a star layout centered on the top team.
#
# Output: figures/03_tournament_dominance_network.png
# ==============================================================================

source("R/00_config.R")
library(igraph)

## ---- 1. Load data ------------------------------------------------------------
results_df <- load_csv_safe(RESULTS_CSV)

## ---- 2. Pick the event with the most matches, build the edge list -----------
target_event_id <- results_df %>%
  count(event_id, sort = TRUE) %>%
  slice(1) %>%
  pull(event_id)

tournament_data <- results_df %>%
  filter(event_id == target_event_id) %>%
  filter(!is.na(match_winner)) %>%
  mutate(
    winner_name = ifelse(match_winner == 1, as.character(team_1), as.character(team_2)),
    loser_name  = ifelse(match_winner == 1, as.character(team_2), as.character(team_1))
  ) %>%
  select(winner = winner_name, loser = loser_name) %>%
  na.omit()

## ---- 3. Build and analyze the graph ------------------------------------------
g <- graph_from_data_frame(tournament_data, directed = TRUE)
g <- simplify(g, remove.multiple = TRUE, remove.loops = TRUE)

degree_out <- degree(g, mode = "out")
cat("Wins (out-degree):\n")
print(sort(degree_out, decreasing = TRUE))

betweenness_centrality <- betweenness(g, directed = TRUE)
cat("\nBetweenness centrality:\n")
print(sort(betweenness_centrality, decreasing = TRUE))

eigen_centrality_scores <- eigen_centrality(g, directed = TRUE)$vector
cat("\nEigenvector centrality:\n")
print(sort(eigen_centrality_scores, decreasing = TRUE))

communities <- cluster_louvain(as.undirected(g))
cat("\nCommunity membership:\n")
print(membership(communities))

## ---- 4. Visualize -------------------------------------------------------------
V(g)$size         <- degree(g, mode = "out") * 2.5 + 5
V(g)$frame.color  <- "black"
V(g)$label.color  <- "black"
V(g)$label.cex    <- 0.8
V(g)$label.family <- "sans"

E(g)$arrow.size <- 0.2
E(g)$edge.color <- "gray80"
E(g)$curved     <- 0.1

community_colors <- get_qualitative_palette(length(unique(membership(communities))))
V(g)$color <- community_colors[membership(communities)]

set.seed(123)
central_node <- V(g)[which.max(degree(g, mode = "out"))]

png(file.path(FIGURES_DIR, "03_tournament_dominance_network.png"), width = 1000, height = 800, res = 120)
plot(
  g,
  layout = layout_as_star(g, center = central_node),
  main = paste("Dominance Network & Communities for Event ID:", target_event_id),
  vertex.label = V(g)$name
)
legend(
  x = "topright",
  legend = paste("Community", unique(membership(communities))),
  fill = community_colors,
  bty = "n",
  title = "Competitive Clusters",
  cex = 0.8
)
dev.off()
