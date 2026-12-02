# Step 7: prepare the small data files the dashboard needs
# Plain words: copies the result tables into app/data, and keeps only the
# Richmond 2026 match columns the dashboard uses. This makes the app folder
# self-contained, so it runs on any server or after cloning the repo.
library(dplyr)

dir.create("app/data", showWarnings = FALSE)

# result tables made by steps 3-5, copied as they are
for (f in c("team_richmond_profile.csv", "team_richmond_quarters.csv", "team_league_link.csv",
            "team_margin_model.csv", "richmond_five_seasons.csv",
            "young_tracker_2026.csv", "young_tracker_by_game_2026.csv",
            "match_demands_2026.csv", "match_demands_by_team_2026.csv",
            "quarters_by_team_2026.csv", "team_matches_2026.csv")) {
  file.copy(file.path("outputs", f), file.path("app/data", f), overwrite = TRUE)
}

# Richmond 2026 home-and-away matches: only the columns the dashboard uses
read.csv("data/clean/team_match.csv") %>%
  mutate(is_final = as.logical(is_final)) %>%
  filter(team == "Richmond", season == 2026, !is_final) %>%
  select(round_number, opponent, score, opp_score, margin,
         q1_margin, q2_margin, q3_margin, q4_margin) %>%
  arrange(round_number) %>%
  write.csv("app/data/richmond_matches_2026.csv", row.names = FALSE)

print(list.files("app/data"))

