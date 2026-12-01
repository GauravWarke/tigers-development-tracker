# Step 8: match demands benchmark (R)
# Plain words: what does a real AFL game ask of each position group?
# For midfielders, forwards, backs and rucks, we work out per-full-game
# contested possessions, pressure acts, tackles and disposals in 2026,
# for Richmond, for the top-four teams, and for the whole league.
# These are the match targets a training drill can be compared against.
# Limit: this is the match side only. Training data would fill in the other side.
#
# Input:  data/clean/player_match.csv, data/clean/team_match.csv
# Output: outputs/match_demands_2026.csv

library(dplyr)
library(tidyr)

MIN_TOG <- 20   # leave out games under 20% time on ground (mostly late substitutes)

# position code -> position group
group_of <- function(pos) case_when(
  pos %in% c("C", "WL", "WR", "R", "RR") ~ "Midfielders",
  pos == "RK" ~ "Rucks",
  pos %in% c("FF", "CHF", "HFFL", "HFFR", "FPL", "FPR") ~ "Forwards",
  pos %in% c("FB", "CHB", "HBFL", "HBFR", "BPL", "BPR") ~ "Backs",
  TRUE ~ NA_character_          # INT, SUB, EMERG = bench, no position
)

p <- read.csv("data/clean/player_match.csv") %>%
  mutate(is_final = as.logical(is_final)) %>%
  filter(season == 2026, !is_final)

# Each player's usual position = his most common named (non-bench) position in 2026
usual <- p %>%
  mutate(group = group_of(named_position)) %>%
  filter(!is.na(group)) %>%
  count(player_id, group) %>%
  group_by(player_id) %>% slice_max(n, n = 1, with_ties = FALSE) %>% ungroup() %>%
  select(player_id, group)

# Top four on the 2026 ladder: most wins, then percentage
ladder <- read.csv("data/clean/team_match.csv") %>%
  mutate(is_final = as.logical(is_final)) %>%
  filter(season == 2026, !is_final) %>%
  group_by(team) %>%
  summarise(wins = sum(margin > 0), pct = 100 * sum(score) / sum(opp_score), .groups = "drop") %>%
  arrange(desc(wins), desc(pct))
top4 <- head(ladder$team, 4)

# Per full game = count / (time on ground % / 100)
metrics <- c("contested_poss", "pressure_acts", "tackles", "disposals")
games <- p %>%
  filter(tog_pct >= MIN_TOG) %>%
  inner_join(usual, by = "player_id") %>%
  mutate(across(all_of(metrics), ~ .x / (tog_pct / 100)))

summarise_by <- function(d, label) {
  d %>% group_by(group) %>%
    summarise(across(all_of(metrics), mean), player_games = n(), .groups = "drop") %>%
    mutate(team_group = label)
}

demands <- bind_rows(
  summarise_by(filter(games, team == "Richmond"), "Richmond"),
  summarise_by(filter(games, team %in% top4), "Top four"),
  summarise_by(games, "League")
) %>%
  pivot_longer(all_of(metrics), names_to = "metric", values_to = "per_full_game") %>%
  select(group, metric, team_group, per_full_game, player_games) %>%
  mutate(per_full_game = round(per_full_game, 1))

# Gap: Richmond minus top four, in the same position group and metric
gap <- demands %>%
  select(-player_games) %>%
  pivot_wider(names_from = team_group, values_from = per_full_game) %>%
  mutate(gap_vs_top4 = round(Richmond - `Top four`, 1))

dir.create("outputs", showWarnings = FALSE)
write.csv(gap, "outputs/match_demands_2026.csv", row.names = FALSE)
cat("Top four:", paste(top4, collapse = ", "), "\n")
print(gap, n = 20)
