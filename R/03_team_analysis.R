# Step 3: team analysis (R)
# Plain words:
#   For every AFL match in 2026, take each team's numbers minus its opponent's
#   ("differentials"). Then ask: which differentials go with winning margin
#   across the league, and where was Richmond furthest behind?
#   Also: which quarter did Richmond lose by the most?
# Input:  data/clean/team_match.csv  (made by python/02_clean_and_audit.py)
# Output: outputs/team_*.csv

library(dplyr)
library(tidyr)

team <- read.csv("data/clean/team_match.csv") %>%
  mutate(is_final = as.logical(is_final)) %>%   # Python wrote True/False as text
  filter(season == 2026, !is_final)          # home-and-away games only

stats <- c("contested_poss", "clearances", "inside50s", "tackles",
           "pressure_acts", "intercepts", "turnovers", "score_involvements")
diff_cols <- paste0(stats, "_diff")

# ---- 1. League: how strongly does each differential go with margin? --------
# cor() = correlation, from -1 to 1. Closer to 1 = winning that stat goes with winning the game.
league_link <- data.frame(
  stat = stats,
  correlation_with_margin = sapply(diff_cols, function(d) round(cor(team[[d]], team$margin), 2))
) %>% arrange(desc(abs(correlation_with_margin)))

# A simple linear model: margin explained by four differentials together.
model <- lm(margin ~ contested_poss_diff + inside50s_diff + pressure_acts_diff + turnovers_diff, data = team)
model_table <- data.frame(term = names(coef(model)), estimate = round(coef(model), 2),
                          p_value = round(summary(model)$coefficients[, 4], 4))
model_r2 <- round(summary(model)$r.squared, 2)

# ---- 2. Richmond vs the league average for each differential --------------
ric <- team %>% filter(team == "Richmond")
league_sd <- sapply(diff_cols, function(d) sd(team[[d]]))
ric_profile <- data.frame(
  stat = stats,
  richmond_avg_diff = round(colMeans(ric[diff_cols]), 1),
  richmond_rank_of_18 = sapply(diff_cols, function(d) {
    avg <- team %>% group_by(team) %>% summarise(v = mean(.data[[d]]))
    rank(-avg$v)[avg$team == "Richmond"]
  })
) %>% mutate(gap_in_sd = round(richmond_avg_diff / league_sd[paste0(stat, "_diff")], 2)) %>%
  arrange(gap_in_sd)

# ---- 3. Richmond by quarter ------------------------------------------------
quarters <- ric %>%
  select(match_id, margin, q1_margin, q2_margin, q3_margin, q4_margin) %>%
  pivot_longer(starts_with("q"), names_to = "quarter", values_to = "q_margin") %>%
  mutate(game_type = ifelse(margin <= -40, "Lost by 40+", "Other games"))

quarter_summary <- quarters %>%
  group_by(game_type, quarter) %>%
  summarise(games = n(), avg_margin = round(mean(q_margin), 1),
            quarters_won = sum(q_margin > 0), .groups = "drop")

league_q <- team %>% summarise(across(c(q1_margin, q2_margin, q3_margin, q4_margin), ~ round(sd(.x), 1)))

# ---- 4. Save -----------------------------------------------------------------
write.csv(league_link, "outputs/team_league_link.csv", row.names = FALSE)
write.csv(model_table, "outputs/team_margin_model.csv", row.names = FALSE)
write.csv(ric_profile, "outputs/team_richmond_profile.csv", row.names = FALSE)
write.csv(quarter_summary, "outputs/team_richmond_quarters.csv", row.names = FALSE)
cat("Model R-squared:", model_r2, "\n")

