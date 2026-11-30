# Richmond 2026 tracker - Step 1: get the data (simple version)
#
# What this script does, in plain words:
#   1. Downloads player stats for every AFL match in 2025 and 2026.
#   2. Downloads the match results (scores) for the same two seasons.
#   3. Downloads player details for 2026 (we need date of birth for the under-23 rule).
#   4. Saves everything as CSV files in a "data" folder, plus a small log.
#
# Data source: the official AFL website, read through the fitzRoy package.
# Backup source: AFL Tables. It is used only if the AFL website fails.
#   Note: AFL Tables has fewer columns (no pressure acts, no score involvements),
#   so the log records which source was used and the later steps check it.
#
# Run it from the project folder (Richmond-Tracker), not from the R folder.

library(fitzRoy)   # downloads AFL data
library(dplyr)     # bind_rows(), mutate(), select()

dir.create("data", showWarnings = FALSE)

# ---- Two small helpers: try the AFL website first, AFL Tables second ---------
# tryCatch() means: "try the first line; if it gives an error, run the second".
get_stats <- function(year) {
  tryCatch(
    fetch_player_stats(season = year, source = "AFL") %>%
      mutate(season = year, data_source = "AFL official"),
    error = function(e) {
      fetch_player_stats(season = year, source = "afltables") %>%
        mutate(season = year, data_source = "AFL Tables (backup)")
    }
  )
}

get_results <- function(year) {
  tryCatch(
    fetch_results(season = year, source = "AFL") %>%
      mutate(season = year, data_source = "AFL official"),
    error = function(e) {
      fetch_results(season = year, source = "afltables") %>%
        mutate(season = year, data_source = "AFL Tables (backup)")
    }
  )
}

# ---- 1. Player stats: one row per player per match --------------------------
player_match <- bind_rows(get_stats(2025), get_stats(2026)) %>%
  select(where(~ !is.list(.x)))   # drop any nested columns so the CSV saves cleanly

write.csv(player_match, "data/player_match_2025_2026.csv", row.names = FALSE)

# ---- 2. Match results: one row per match ------------------------------------
results_raw <- bind_rows(get_results(2025), get_results(2026))

results <- results_raw %>% select(where(~ !is.list(.x)))
write.csv(results, "data/results_2025_2026.csv", row.names = FALSE)

# ---- 2b. Quarter scores: one row per team per quarter ------------------------
# The AFL results table keeps quarter scores inside a nested column.
# unnest() opens that column up into normal rows (4 quarters per team per match).
# This only exists in the AFL official source, so skip it if the backup was used.
if ("homeTeamScore.periodScore" %in% names(results_raw)) {
  home_q <- results_raw %>%
    select(match.matchId, season, quarters = homeTeamScore.periodScore) %>%
    tidyr::unnest(quarters) %>% mutate(side = "home")
  away_q <- results_raw %>%
    select(match.matchId, season, quarters = awayTeamScore.periodScore) %>%
    tidyr::unnest(quarters) %>% mutate(side = "away")
  quarter_scores <- bind_rows(home_q, away_q) %>% select(where(~ !is.list(.x)))
  write.csv(quarter_scores, "data/quarter_scores_2025_2026.csv", row.names = FALSE)
}

# ---- 3. Player details: date of birth, height, etc. -------------------------
# No backup here: AFL Tables does not offer this table.
player_details <- fetch_player_details(season = 2026, source = "AFL") %>%
  select(where(~ !is.list(.x)))

write.csv(player_details, "data/player_details_2026.csv", row.names = FALSE)

# ---- 4. Log: what we downloaded, from where, and how many rows --------------
export_log <- data.frame(
  table  = c("player_match", "results", "player_details"),
  rows   = c(nrow(player_match), nrow(results), nrow(player_details)),
  source = c(paste(unique(player_match$data_source), collapse = " + "),
             paste(unique(results$data_source), collapse = " + "),
             "AFL official"),
  exported_at = format(Sys.time(), "%Y-%m-%d %H:%M")
)

write.csv(export_log, "data/export_log.csv", row.names = FALSE)
print(export_log)
