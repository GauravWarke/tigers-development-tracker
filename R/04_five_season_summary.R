# Step 4: Richmond's last five seasons (2022-2026), home-and-away only
# Plain words: download match results for each season and count Richmond's
# wins, losses, draws, average score for and against, and percentage.
# Percentage = points for / points against x 100 (the AFL ladder tiebreaker).
library(fitzRoy)
library(dplyr)

one_season <- function(year) {
  fetch_results(season = year, source = "AFL") %>%
    filter(grepl("^(Round|Opening Round)", round.name)) %>%      # drop finals
    filter(match.homeTeam.name == "Richmond" | match.awayTeam.name == "Richmond") %>%
    mutate(
      season  = year,
      ric_for = ifelse(match.homeTeam.name == "Richmond",
                       homeTeamScore.matchScore.totalScore, awayTeamScore.matchScore.totalScore),
      ric_against = ifelse(match.homeTeam.name == "Richmond",
                           awayTeamScore.matchScore.totalScore, homeTeamScore.matchScore.totalScore)
    ) %>%
    select(season, round.name, ric_for, ric_against)
}

five <- bind_rows(lapply(2022:2026, one_season))

summary_5 <- five %>%
  group_by(season) %>%
  summarise(games = n(), wins = sum(ric_for > ric_against), losses = sum(ric_for < ric_against),
            draws = sum(ric_for == ric_against), avg_for = round(mean(ric_for), 1),
            avg_against = round(mean(ric_against), 1),
            percentage = round(100 * sum(ric_for) / sum(ric_against), 1))

write.csv(summary_5, "outputs/richmond_five_seasons.csv", row.names = FALSE)
print(summary_5)

