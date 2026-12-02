# Step 9: data for comparing Richmond with any other club (R)
# Plain words: builds three small tables, one row per club, so the dashboard can
# put Richmond next to whichever club is picked in a dropdown.
#   1. match demands per position group, for every club
#   2. average quarter margin, for every club
#   3. every club's 2026 games, round by round, with the main differentials
#
# Input:  data/clean/player_match.csv, data/clean/team_match.csv
# Output: outputs/match_demands_by_team_2026.csv, outputs/quarters_by_team_2026.csv,
#         outputs/team_matches_2026.csv

library(dplyr)
library(tidyr)

MIN_TOG <- 20
metrics <- c("contested_poss", "pressure_acts", "tackles", "disposals")

group_of <- function(pos) case_when(
  pos %in% c("C", "WL", "WR", "R", "RR") ~ "Midfielders",
  pos == "RK" ~ "Rucks",
  pos %in% c("FF", "CHF", "HFFL", "HFFR", "FPL", "FPR") ~ "Forwards",
  pos %in% c("FB", "CHB", "HBFL", "HBFR", "BPL", "BPR") ~ "Backs",
  TRUE ~ NA_character_)

p <- read.csv("data/clean/player_match.csv") %>%
  mutate(is_final = as.logical(is_final)) %>% filter(season == 2026, !is_final)
tm <- read.csv("data/clean/team_match.csv") %>%
  mutate(is_final = as.logical(is_final)) %>% filter(season == 2026, !is_final)

# 1. Match demands for every club (same method as R/06_match_demands.R)
usual <- p %>% mutate(group = group_of(named_position)) %>% filter(!is.na(group)) %>%
  count(player_id, group) %>% group_by(player_id) %>%
  slice_max(n, n = 1, with_ties = FALSE) %>% ungroup() %>% select(player_id, group)

demands <- p %>% filter(tog_pct >= MIN_TOG) %>% inner_join(usual, by = "player_id") %>%
  mutate(across(all_of(metrics), ~ .x / (tog_pct / 100))) %>%
  group_by(team, group) %>%
  summarise(across(all_of(metrics), ~ round(mean(.x), 1)), player_games = n(), .groups = "drop") %>%
  pivot_longer(all_of(metrics), names_to = "metric", values_to = "per_full_game")

# 2. Average quarter margin for every club
quarters <- tm %>%
  pivot_longer(c(q1_margin, q2_margin, q3_margin, q4_margin), names_to = "quarter", values_to = "q_margin") %>%
  group_by(team, quarter) %>%
  summarise(avg_margin = round(mean(q_margin), 1), quarters_won = sum(q_margin > 0),
            games = n(), .groups = "drop")

# 3. Every club's games, round by round
matches <- tm %>%
  select(team, round_number, opponent, score, opp_score, margin,
         contested_poss_diff, inside50s_diff, clearances_diff, turnovers_diff,
         pressure_acts_diff, tackles_diff) %>%
  arrange(team, round_number)

write.csv(demands, "outputs/match_demands_by_team_2026.csv", row.names = FALSE)
write.csv(quarters, "outputs/quarters_by_team_2026.csv", row.names = FALSE)
write.csv(matches, "outputs/team_matches_2026.csv", row.names = FALSE)
cat("clubs:", n_distinct(demands$team), "| demand rows:", nrow(demands),
    "| quarter rows:", nrow(quarters), "| match rows:", nrow(matches), "\n")
