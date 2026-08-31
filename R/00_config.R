# ==============================================================================
# 00_config.R
# ------------------------------------------------------------------------------
# Shared configuration, file paths, constants and helper functions used across
# every analysis script in this project. Source this file first (main.R does
# this automatically).
# ==============================================================================

## ---- Required packages ------------------------------------------------------
# Installed conditionally so the project runs cleanly on a fresh machine.
required_packages <- c(
  "dplyr", "tidyr", "ggplot2", "cluster",
  "igraph", "ggraph", "maps", "RColorBrewer"
)

installed <- rownames(installed.packages())
missing_packages <- setdiff(required_packages, installed)

if (length(missing_packages) > 0) {
  message(
    "Installing missing packages: ", paste(missing_packages, collapse = ", ")
  )
  install.packages(missing_packages)
}

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
})

## ---- Data paths ---------------------------------------------------------
# All raw CSVs are expected to live in the data/ folder at the project root.
# See data/README.md for the expected file names and columns.
DATA_DIR <- "data"

ECONOMY_CSV <- file.path(DATA_DIR, "economy.csv")
RESULTS_CSV <- file.path(DATA_DIR, "results.csv")
PLAYERS_CSV <- file.path(DATA_DIR, "players.csv")

FIGURES_DIR <- "figures"
if (!dir.exists(FIGURES_DIR)) dir.create(FIGURES_DIR)

## ---- Buy-type thresholds ------------------------------------------------
# Used by the team playstyle clustering analysis (R/02) to classify rounds
# by total equipment value.
ECO_ROUND_THRESH <- 10000  # below this  -> eco / save round
FULL_BUY_THRESH  <- 20000  # at or above -> full buy round
# Anything in between is treated as a force buy.

## ---- Helper: safe CSV loader ---------------------------------------------
#' Read a CSV file with a clear, actionable error message if it's missing.
#'
#' @param path Path to the CSV file.
#' @return A data frame with original column names preserved (check.names = FALSE),
#'   which matters for columns like "1_winner" that would otherwise become "X1_winner".
load_csv_safe <- function(path) {
  tryCatch(
    read.csv(path, check.names = FALSE),
    error = function(e) {
      stop(
        sprintf(
          "Could not read '%s'.\nMake sure the CSV exists in the data/ folder (see data/README.md).",
          path
        ),
        call. = FALSE
      )
    }
  )
}

## ---- Helper: consistent color palette ------------------------------------
#' Get a qualitative color palette of a given length, falling back to
#' rainbow() if RColorBrewer isn't available or the palette is too short.
#'
#' @param n Number of distinct colors needed.
#' @param palette RColorBrewer palette name (default "Set1").
#' @return A character vector of `n` hex color codes.
get_qualitative_palette <- function(n, palette = "Set1") {
  if (requireNamespace("RColorBrewer", quietly = TRUE) && n > 2) {
    colorRampPalette(RColorBrewer::brewer.pal(9, palette))(n)
  } else {
    rainbow(n)
  }
}

## ---- Shared ggplot theme ---------------------------------------------------
#' A consistent, publication-style ggplot theme used across all plots
#' in this project.
theme_report <- function(base_size = 14) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      plot.title       = ggplot2::element_text(hjust = 0.5, face = "bold"),
      plot.subtitle    = ggplot2::element_text(hjust = 0.5),
      panel.grid.minor = ggplot2::element_blank()
    )
}
